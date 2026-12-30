# ADR-0292: Names of machines, with a resolver of our own

- Status: Proposed (2026-12-30); built
- Date: 2026-12-30
- Tags: library, network, DNS, security, ADR-0291, stage S4 of `docs/design/std-for-real-programs-2026-12-29.md`
- Tests: `compiler/selfhost/tests/std_dns_tests.ax`, `scripts/ax-dns-fuzz.py`

## Context

`connect` and `http::get` took addresses and `localhost` only (ADR-0291). The C library has `getaddrinfo`. It waits without a limit that a program can set, it cannot be
tested without a network, and it will not be there when programs do without libc.

## Decision

1. **The messages are pure functions** (`std::dns`): a question, and an answer read against the id, name and kind that were asked. A compressed name must go
   backwards with each jump, a name has at most 255 bytes, a chain at most 16 aliases. An answer to something else is `NotOurs` and is ignored: were it a
   failure, anybody could stop a lookup with a wrong datagram.
2. **The resolver is in `std::net`** and needs only the effect `Net`, so the rows of `connect` and `get` stay as they were. `Net` has four new operations: `net_udp`,
   `net_say`, `net_hear`, `net_names`. The last one gives the texts of /etc/hosts and /etc/resolv.conf. The handler `Names(hosts, settings)` inside another one replaces
   only those texts: for tests, and for programs that want their own servers. There a server may have a port, which the file of other programs cannot say.
3. **Against forged answers**: a new socket, and so a new port chosen by the system, for each try; a random id for each question from the system's generator; the socket is connected,
   so the system drops what comes from another address or port; id and question must match. There is no DNSSEC: whoever sits on the way can still lie. TLS is what proves a server.
4. **IPv4 and IPv6 are asked for at once.** After an IPv4 address the other answer gets half a second more, because some servers never answer for IPv6. After an
   IPv6 address the IPv4 one is waited for, since this machine may have no IPv6.
5. **`connect` tries the addresses one after the other** inside its one time limit, IPv6 and IPv4 in turn. While others are left, one gets its share of the time and at most 2 seconds.
6. **Search domains only for names with fewer than `ndots` dots**, and a failing server ends the search. glibc also tries `example.org.my.domain` after `example.org` was not found, which tells
   the name to others and lets them answer for it. musl does as we do.
7. **`localhost` and `*.localhost` are this machine**, whatever /etc/hosts or a server says (RFC 6761). `127.1` or `0x7f.1` are neither address nor name: some programs read them as
   addresses, and a filter that sees a name there would be passed.
8. **On a Mac /etc/resolv.conf is read too.** It has the servers of the main network. Names that only a VPN with its own servers or Bonjour (`.local`) knows are not found. `getaddrinfo` in a
   helper process would know them, but it needs a second program beside each one, and a call in the program itself would wait without a limit. Until somebody needs it, `Names` is the way out.

## Consequences

- `std::sys` has two error numbers that no system uses, `ENOHOST` 201 and `ENODNS` 202, so that "no such name" and "no server" can be told apart.
- `http::client("http://name")` no longer fails for an unknown name; the first `ask` does. The name is looked up again for each new connection, so a client follows a server that moves.
- A program that calls `connect` or a client of `std::http` is about 70 KB larger, a server 2 to 4 KB. Others are as before.
- One lookup leaves about 8 KB in a default build and nothing with `AX_MEMORY=collected`. There is no cache; the system often has one (`127.0.0.53`).
- An own handler of `Net` that is not laid over another one needs the four new clauses.
- /etc/nsswitch.conf is not read: names from LDAP or mDNS are found only where the system's own server knows them.

## Alternatives

| Way | Why not |
|---|---|
| `getaddrinfo` everywhere | no time limit, no test in memory, libc for ever |
| One operation `net_find(name)`, with the resolver in the handler | servers that never connect would carry it, and a test could not reach it |
| EDNS with larger datagrams | they are cut on some ways; an answer over 512 bytes is rare for addresses and goes over TCP |
| Both families at once (RFC 8305) | two connections open at a time need fibers; it can come with them |
| A cache | it has to know when the network changes; the system's server does |
