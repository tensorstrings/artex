# ADR-0291: HTTP/1.1 and sockets in the library

- Status: Proposed (2026-12-29); built
- Date: 2026-12-29
- Tags: library, network, HTTP, security, ADR-0191, ADR-0285, stage S4 of `docs/design/std-for-real-programs-2026-12-29.md`
- Tests: `compiler/selfhost/tests/std_http_tests.ax`, `std_net_tests.ax`, `scripts/ax-http-fuzz.py`

## Context

`std::net` had sockets as bare numbers over raw memory, and there was no HTTP at all: a program that serves or asks had to write its own. Fibers and TLS come later, and what is made now must not be in their way.

## Decision

1. **One parser and one writer, for requests and answers, used by client and server.** They do no input or output. `feed` takes bytes cut anywhere. So the same
   code can be tested byte by byte, fuzzed, and later used by a server with fibers or over TLS.
2. **The parser is strict and has no switch to make it lenient.** Where RFC 9112 lets a reader choose, it refuses: a bare LF, any second `Content-Length`
   even with the same number, `Transfer-Encoding` that is not exactly one `chunked` or that comes in HTTP/1.0. Trailers are checked and dropped.
   Smuggling needs two readers that disagree; a refused message cannot be read in two ways. After a refusal the connection ends.
3. **Limits are there from the first byte** and have values when none are given: line 8 KB, 100 headers, 64 KB before the body, body 16 MB. The sum of the chunks
   is held against the limit before a chunk is read.
4. **A request costs no memory.** A default build never frees, so the message, its table of places and the answer are buffers that are used again, and
   the parser works with numbers inside. A `Result` is made only at the public border. The price: a `Message` is good only until its handler
   ends. Texts taken from it are copies.
5. **Making connections is the effect `Net`**, with `Network` for the system and `MemoryNetwork` for tests; the bytes go through `Stream`, as for files. A writer writes
   all or answers the error, and SIGPIPE is off from the first socket on. `Listener`, `Conn` and `Addr` are types; errors are `Result`s.
6. **`listen` has no default host.** Who can connect is a decision of the program and stands in its text.
7. **The server serves one connection at a time and gives way.** It keeps a connection only while nobody else waits: then the answer says `connection: close`, and
   an idle connection gets 10 ms more. A whole request has one time limit, so a client that sends a byte now and then does not hold the server.
   An end with bytes still unread first says that nothing more comes and reads for at most half a second, or the client would lose the answer.
8. **The client asks again only once, only on a connection that was used before, and only for methods that may be repeated** (GET, HEAD, PUT, DELETE, OPTIONS, TRACE). For
   a POST it answers the error: nobody knows whether it was done.
9. **Left out**: DNS (names answer an error, only addresses and `localhost` connect), TLS, redirects, bodies that are streamed. Each needs its own decision.

## Consequences

- Two requests that come together on one connection are answered together with the time of parsing alone: about 100,000 requests/s; one after another 52,000;
  with 50 clients that each get their own connection about 22,000 (one core, loopback, `hello, world`). The parser reads 425 MB/s with our own back end and 542 with LLVM's.
- Memory was flat at 2.4 MB over 9 million requests. A handler that copies a body leaves the copy in a default build; such servers are built with `AX_MEMORY=collected`.
- A program without `use std::http` has the same size as before. A small server is 255 KB, a program that only parses 158 KB.
- Some old clients that send a bare LF are refused. That is meant.
- One slow handler holds everybody. Several processes on one listener are the way out until there are fibers.
- A Failure that leaves the handler ends `serve` and does not close that connection, since a `defer` may not perform an operation.
- The numbers of the Mac are written from its headers and checked by the Mac job of CI only.

## Alternatives

| Way | Why not |
|---|---|
| One reader for the server and one for the client | two sets of rules that drift apart, which is the fault that smuggling uses |
| A lenient mode | it would be switched on once and stay |
| The headers as a `Dict` for each request | memory for each request, and it hides that a header came twice |
| `serve` accepts new connections while one is open, with `poll` | it is a second, worse form of fibers |
| Sockets as `Fs`-like operations of `Stream` | a program that only reads files would be able to connect |
