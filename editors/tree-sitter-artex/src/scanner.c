// scanner.c - the bracket that continues an expression or a type: `f (x)`, `xs [0]`, `List [T]`.
// Hand-written and tracked; everything else in src/ is generated.
//
// This is the line-start rule of compiler/selfhost/lexer.ax (lex_punct, lx_nl_before):
//   * a `(` or `[` with only whitespace between it and the start of its line opens a new expression;
//   * so does a `(` directly after a space or tab, when the last token was a `)`;
//   * so does one behind `return`: it opens the value;
//   * any other `(` or `[` continues what it follows;
//   * a line that starts with `-1 =>`, `-1 | 2 =>` or `-1 if c =>` is the next arm of a `match` (lx_neg_arm).
//
// The first case needs no memory: the parser calls the scanner again after each comment, and the
// lexer too looks back only as far as the last comment. The second does, because a scanner cannot
// look back. So the scanner reads each `)` itself and looks ahead: if the next token is a `(` after
// a gap, `gap_paren` is set until that `(` is read. In the same way it reads each `return` itself, and
// sets `value_bracket` when a bracket comes next. The two flags are the whole state.

#include "tree_sitter/alloc.h"
#include "tree_sitter/parser.h"

// The order of `externals` in grammar.js.
enum TokenType {
  CONTINUING_PAREN,
  CONTINUING_BRACKET,
  OPEN_PAREN,
  CLOSE_PAREN,
  OPEN_BRACKET,
  RETURN,
  ARM_MINUS,
};

typedef struct {
  bool gap_paren;
  bool value_bracket;
} Scanner;

void *tree_sitter_artex_external_scanner_create(void) { return ts_calloc(1, sizeof(Scanner)); }
void tree_sitter_artex_external_scanner_destroy(void *payload) { ts_free(payload); }

unsigned tree_sitter_artex_external_scanner_serialize(void *payload, char *buffer) {
  buffer[0] = ((Scanner *)payload)->gap_paren;
  buffer[1] = ((Scanner *)payload)->value_bracket;
  return 2;
}

void tree_sitter_artex_external_scanner_deserialize(void *payload, const char *buffer, unsigned length) {
  ((Scanner *)payload)->gap_paren = length > 0 && buffer[0];
  ((Scanner *)payload)->value_bracket = length > 1 && buffer[1];
}

static void skip_line_comment(TSLexer *lexer) {
  while (lexer->lookahead != '\n' && !lexer->eof(lexer)) lexer->advance(lexer, false);
}

// Just past a `/*`: skip to the end of the comment. They nest (lexer.ax scan_block_comment).
static void skip_block_comment(TSLexer *lexer) {
  for (unsigned depth = 1; depth > 0 && !lexer->eof(lexer);) {
    int32_t c = lexer->lookahead;
    lexer->advance(lexer, false);
    if (c == '*' && lexer->lookahead == '/') {
      depth--;
      lexer->advance(lexer, false);
    } else if (c == '/' && lexer->lookahead == '*') {
      depth++;
      lexer->advance(lexer, false);
    }
  }
}

// Is the next token a `(` directly after a space or tab?
static bool gap_paren_follows(TSLexer *lexer) {
  bool gap = false;
  for (;;) {
    switch (lexer->lookahead) {
      case ' ':
      case '\t':
        gap = true;
        lexer->advance(lexer, false);
        break;
      case '\r':
      case '\n':
        gap = false;
        lexer->advance(lexer, false);
        break;
      case '/':
        gap = false;
        lexer->advance(lexer, false);
        if (lexer->lookahead == '/') {
          skip_line_comment(lexer);
        } else if (lexer->lookahead == '*') {
          lexer->advance(lexer, false);
          skip_block_comment(lexer);
        } else {
          return false;
        }
        break;
      default:
        return gap && lexer->lookahead == '(';
    }
  }
}

static bool is_word(int32_t c) {
  return c == '_' || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

static void skip_gap(TSLexer *lexer) {
  while (lexer->lookahead == ' ' || lexer->lookahead == '\t') lexer->advance(lexer, false);
}

// Behind the `-` that starts a line: integers with `|` between them, then `=>` or a guard with one.
static bool negative_arm_follows(TSLexer *lexer) {
  for (;;) {
    skip_gap(lexer);
    if (lexer->lookahead == '-') {
      lexer->advance(lexer, false);
      skip_gap(lexer);
    }
    if (lexer->lookahead < '0' || lexer->lookahead > '9') return false;
    while (is_word(lexer->lookahead)) lexer->advance(lexer, false);
    skip_gap(lexer);
    if (lexer->lookahead != '|') break;
    lexer->advance(lexer, false);
  }
  if (lexer->lookahead == 'i') {
    lexer->advance(lexer, false);
    if (lexer->lookahead != 'f') return false;
    lexer->advance(lexer, false);
    if (is_word(lexer->lookahead)) return false;
    while (lexer->lookahead != '\n' && lexer->lookahead != '{' && !lexer->eof(lexer)) {
      bool equals = lexer->lookahead == '=';
      lexer->advance(lexer, false);
      if (equals && lexer->lookahead == '>') return true;
    }
    return false;
  }
  if (lexer->lookahead != '=') return false;
  lexer->advance(lexer, false);
  return lexer->lookahead == '>';
}

// Returning false leaves the character to the generated lexer, which also knows the plain `(`, `)`
// and `[`.
bool tree_sitter_artex_external_scanner_scan(void *payload, TSLexer *lexer, const bool *valid_symbols) {
  Scanner *scanner = payload;
  bool line_start = false;
  while (lexer->lookahead == ' ' || lexer->lookahead == '\t' || lexer->lookahead == '\r' ||
         lexer->lookahead == '\n') {
    if (lexer->lookahead == '\n') line_start = true;
    lexer->advance(lexer, true);
  }

  if (lexer->lookahead == ')' && valid_symbols[CLOSE_PAREN]) {
    lexer->advance(lexer, false);
    lexer->mark_end(lexer);
    scanner->gap_paren = gap_paren_follows(lexer);
    lexer->result_symbol = CLOSE_PAREN;
    return true;
  }
  if (lexer->lookahead == 'r' && valid_symbols[RETURN]) {
    for (const char *c = "return"; *c; c++) {
      if (lexer->lookahead != *c) return false;
      lexer->advance(lexer, false);
    }
    if (is_word(lexer->lookahead)) return false;
    lexer->mark_end(lexer);
    while (lexer->lookahead == ' ' || lexer->lookahead == '\t') lexer->advance(lexer, false);
    scanner->value_bracket = lexer->lookahead == '(' || lexer->lookahead == '[';
    lexer->result_symbol = RETURN;
    return true;
  }
  if (lexer->lookahead == '-' && line_start && valid_symbols[ARM_MINUS]) {
    lexer->advance(lexer, false);
    lexer->mark_end(lexer);
    lexer->result_symbol = ARM_MINUS;
    return negative_arm_follows(lexer);
  }
  if (lexer->lookahead == '(' && scanner->value_bracket && valid_symbols[OPEN_PAREN]) {
    scanner->value_bracket = false;
    lexer->result_symbol = OPEN_PAREN;
  } else if (lexer->lookahead == '[' && scanner->value_bracket && valid_symbols[OPEN_BRACKET]) {
    scanner->value_bracket = false;
    lexer->result_symbol = OPEN_BRACKET;
  } else if (lexer->lookahead == '(' && scanner->gap_paren && valid_symbols[OPEN_PAREN]) {
    scanner->gap_paren = false;
    lexer->result_symbol = OPEN_PAREN;
  } else if (lexer->lookahead == '(' && !scanner->gap_paren && !line_start && valid_symbols[CONTINUING_PAREN]) {
    lexer->result_symbol = CONTINUING_PAREN;
  } else if (lexer->lookahead == '[' && !line_start && valid_symbols[CONTINUING_BRACKET]) {
    lexer->result_symbol = CONTINUING_BRACKET;
  } else {
    return false;
  }
  lexer->advance(lexer, false);
  return true;
}
