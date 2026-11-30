# MidBot: the spare key is in the DHT

*DNS answers that misdirect, a signed spare in the BitTorrent DHT, an attack above 500 Gbps, and orders aimed mostly at Chinese clouds*

**Nokia Deepfield ERT**

**First published: 2026-11-28**

> **Content warning:** This report and its indicator files quote malware artifacts, including C2 domain names chosen by the operator. Some are crude or hateful, and one indicator names a real person. We redact slurs in the prose; the [indicator files](iocs/) reproduce every name verbatim so that defenders can match and block them precisely.

In November, we found evidence linking a botnet to an attack that exceeded 500 Gbps. Most of its orders went to targets in China, above all Chinese clouds and carriers, which almost none of the other families in our telemetry bother with. Finding where it takes those orders from is harder than it should be: its DNS answers are deliberately wrong, and its spare lives in the BitTorrent distributed hash table (DHT), under a key of its own.

The bot is MidBot, and the wrong answers are its first trick. On 29 October, its nine domain names all returned the same seven addresses, none of them a controller; XOR-decoded, all seven answered with a signature that verified against the key built into the bot. A blocklist built from the raw answers would have been quite precise about the wrong hosts.

Neither address book issues orders. Those come from command-and-control (C2) servers over authenticated TCP, sometimes by way of another infected device, and they were still arriving in late November. We named it MidBot in our [29 October disclosure](https://infosec.exchange/@deepfield/117525215025115653) and keep that name here. Within hours, and independently, [CNCERT named it VeilDHT](https://www.secrss.com/articles/95215), with sample analysis by NSFOCUS’s Fuying Lab; [NSFOCUS](https://nsfocusglobal.com/risk-alert-widespread-propagation-of-the-emerging-veildht-botnet/) published an English version on 26 November. Their account fills in parts of the story we could not see.

The targeting is the unusual part. From 29 October to 27 November, 65% of the target addresses MidBot named were in mainland China, mostly on web ports, for about a minute at a time: gone in sixty seconds, mostly. Only one of the 17 other families in our telemetry that named at least 50 targets that month aimed a larger share at mainland China; for half of them, the share was under 2%.

We follow the bot’s path in order: how it finds its C2, who answers, and what they tell it to do. Then we go back to what MidBot looked like before it learned to authenticate, and finish with RondoDox, a far noisier botnet that MidBot has been grouped with.

![Steps 1 and 2: an XOR-masked DNS answer, or a signed DHT record as fallback, gives the bot a controller address. Step 3: the controller signs with a pinned key and sends orders. Step 4: in build 113, another bot can relay them; not traced end to end.](command-paths.svg)

## Four builds, one key

[HoneyLabs](https://honeylabs.net/payloads) supplied the binary that started this investigation. On 28 October we collected a loader and 16 Linux executables from `160.119.71[.]27/n2/`, including builds for m68k, SH4 and Xtensa. The m68k entry is not a misprint; MidBot is apparently ready for 1985. Ten had modified UPX headers and six were plain ELFs; once unpacked, all 16 matched the [family YARA rule](detection/midbot_dht_bot.yar). We found no scanner and no persistence mechanism in the bot. [CNCERT](https://www.secrss.com/articles/95215) supplies the missing step: the family spreads by exploiting vulnerabilities in Linux servers and IoT devices, including ASUS routers (CVE-2024-3912) and the Realtek Jungle SDK (CVE-2021-35394). CNCERT also lists two more `/n2/` delivery paths in neighboring address space, which we have not seen serve anything ourselves.

| First observed (2026) | Build verified in | What changed |
|---|---|---|
| 28 Oct | 111 · x86-64 (`70185a40…`) | Nine discovery domains and five C2 ports. |
| 29 Oct | 113 · x86-64 (`5f7dc04d…`) | Same delivery host and C2 key; six more domains and a listener that forwards inbound TCP connections to an upstream. One new name, `concretehomesaruba[.]lat`, was registered that morning. |
| 1 Nov | 115 · x86-64 (`d648aba3…`) | Two domains replaced, still 15. All 16 binaries in this capture carried the same C2 verification key; we verified the build number on x86-64. |
| 13 Nov | 116 · SH4, m68k and little-endian MIPS64 | All three report 116 in their host-information field. On m68k we also recovered build 115’s 15 names, five ports and DHT key. |

The dates in the first column are sightings, not releases. Build 115 comes with a second clock. The registry dates its new [`.lol` name](https://rdap.centralnic.com/lol/domain/internet-freedom-in-south-korea.lol) to 11:55:08 UTC on 1 November and [its `.help` companion](https://rdap.centralnic.com/help/domain/spamhaus.help) to 11:55:09: same registrar, one second apart, both in the build we first saw that day. That looks like one shopping cart. It is not a name on the receipt.

As for what was in the cart: `spamhaus[.]help`, for a bot that goes to some lengths to keep its controllers off blocklists; `internet-freedom-in-south-korea[.]lol`; and, from build 113, `concretehomesaruba[.]lat`. Several of the others are less printable, and stay in the indicator files.

These four are not the first MidBot builds. An unauthenticated predecessor goes back to 31 October 2025, a year before this capture; we return to it [after the tasking](#before-the-crypto-the-plaintext-generation).

MalwareBazaar [listed the m68k sample](https://bazaar.abuse.ch/sample/4832ee7225ed1d49af4604e39ca41465f6fed524642349c4cafcfa1eb03bb609/) and its two 13 November companions as *Mirai*, and the flood code does descend from Mirai. The pinned server key and the `six_sayven` marker, which anyone under fifteen will pronounce correctly, let us be more specific. “MidBot” is our label, not the author’s. The [sample hashes](iocs/hashes.csv) and [configured names](iocs/domains.csv) are in the indicator files.

## The first door: DNS answers that lie

For ordinary DNS lookups, the bot XORs the four bytes of each IPv4 answer with `a3 d7 f4 8e`, so the address a resolver logs is not the address the bot dials. (CNCERT calls these “fake-IP DNS answers”, which is fair: the lie is in the answer, not the question.) It’s always DNS, as the sysadmin haiku goes; this time it is on purpose. On 29 October, seven decoded addresses and five configured ports made 35 address/port pairs. Twenty-seven returned a signature that verified under the bot’s pinned Ed25519 key. The other eight accepted the connection and never produced a signature, a reminder that a port willing to listen is not the same thing as a controller.

Port 443? You keep using that port. Here it does not mean what you think it means. MidBot speaks its own protocol on it, using X25519 for key agreement and XChaCha20-Poly1305 for encrypted frames. Whatever the name suggests, the cryptography is not mid. The key generation is another matter, though not one that gave us a session key or the ability to sign as the server.

## The second door: a signed note in the DHT

As a fallback, the bot looks up a [BEP-44 mutable item](https://www.bittorrent.org/beps/bep_0044.html) in the public BitTorrent DHT. It is the key under the doormat, if the doormat were shared by millions of strangers. It verifies the item with a different Ed25519 key from the one that authenticates its controllers; the spare, as promised, has its own key. It is also older than the lock: plaintext-protocol builds from 19 July 2026, three months before our first capture, already carry the same DHT key and DNS masking. The bot then reads the value as a DNS-format response, and these A records, unlike the ordinary ones, are used as they stand.

That record carries directions; orders never travel in it, and a bot holding a copy can republish it but cannot revise it. The signed records we saw from 30 October to 4 November named eight distinct addresses. None returned a valid C2 handshake during our review. We found the forwarding address; we never saw the mail arrive.

## Who answers

Our first snapshot, on 30 October, was almost entirely South Korean: 198 of the 207 decoded addresses, 152 of which authenticated. Had we stopped there, this section would say something rather different. From 30 October through 28 November, 2,371 distinct IPs returned a valid signature (counting a signed handshake or an authenticated command, never mere mention in one): 1,975 geolocated to Taiwan, 1,732 of them on Chunghwa Telecom’s HiNet (AS3462), and 318 to South Korea. Command receipts reach back to 29 October and add 20 addresses, for 2,391 in all.

Those are addresses that answered as controllers, not a census of infected devices. The census is CNCERT’s: [it counts](https://www.secrss.com/articles/95215) up to 15,805 active bots in a single day and 40,467 infected devices in China from 16 to 26 October, almost two weeks before our first capture. Of the 14 addresses it lists, four are controllers we also saw sign and one is the delivery host we collected from.

### Eight hosting networks

Eight of the addresses sit in hosting networks; many of the rest are subscriber lines, consistent with what we [said on 3 November](https://infosec.exchange/@deepfield/117553290341126899): most of the addresses are bots used as relays. A single 20 November snapshot held 8 likely primary addresses and 250 relay candidates. Seven primaries sent commands on 29 October: AI Datacenter (AS204997), AkileCloud (AS61112), Catixs (AS213169), Fiba Cloud (AS44382), FREAKHOSTING (AS215703), Linkless Communications (AS151419) and Psycho Solutions (AS22761). Host Universal (AS136557) first appeared on 2 November. We saw no ninth network, and none held more than one primary, which is either a deliberate policy or a remarkable coincidence.

### How a bot becomes a relay

A relay never needs to read the orders it carries. Build 113 has a control message that tells a connected bot to listen for incoming TCP connections and pipe each one to an upstream address. If the upstream is a controller and the peer is another bot, the controller answers the handshake and gives the orders; the bot in the middle needs neither the signing key nor an opinion about the orders. MidBot, as it turns out, is also the bot in the middle.

We saw valid controller signatures at many subscriber addresses, but never captured the message that switches the forwarder on or traced a session through both ends of a relay, so the mechanism fits the evidence without being proven in use.

### Cameras or recorders?

Device records associated 1,522 of the 2,371 addresses with camera equipment, a category broad enough to include the box doing the recording. On 43 addresses, 39 of them in Taiwan, a web login, page title or TLS certificate explicitly said “DVR” (digital video recorder) within 24 hours of a MidBot handshake. One Taiwanese address served an AVTECH interface titled “Remote Surveillance, Any time & Any where.” Any time, any where, any controller.

Those are recorder interfaces at MidBot addresses, not confirmed recorder infections. Independent traffic data ties recorders to the attacks themselves: addresses that exchanged MidBot control traffic and sent floods overlapped an earlier cluster identified as DVRs and IP cameras. That puts surveillance equipment among the attack senders without identifying the hardware behind the suspected relay addresses in Taiwan.

### A stable core, a changing relay list

| Observation window (UTC) | Likely primary IPs seen | Relay candidate IPs seen | Relay IPs seen for the first time |
|---|---:|---:|---:|
| 29 Oct–4 Nov | 8 | 942 | 942 |
| 5–11 Nov | 8 | 1,351 | 916 |
| 12–18 Nov | 8 | 818 | 257 |
| 19–25 Nov | 8 | 937 | 245 |
| 26–28 Nov (partial) | 7 | 341 | 23 |

The first and fourth windows look alike until you compare the lists: 942 relay IPs against 937, with only 195 in common. HiNet accounted for 459 of the first list and 807 of the fourth. The core stayed put while the crowd around it changed seats, which is also why a missed sighting is not an outage, and a new subscriber address need not mean a new device.

## What the orders asked for

The October reference build implements 20 Mirai-style flood methods, along with shell access and TCP relaying. Between 29 October and 28 November, 16 of the 20 methods turned up in the orders we recorded, about three quarters of them TCP floods. At the exotic end is a QUIC-shaped UDP flood that imitates a QUIC Initial packet without the packet protection that would make it one. The resemblance is better at a distance.

The orders came to 3,416 distinct command bodies, nearly all asking for 30 or 60 seconds, and together they named 2,572 distinct IP or prefix values.

The proxy broker is a different use of forwarding. Here the bot is told to dial out to a broker rather than listen for another bot. From 29 October through 5 November, the enrollment order arrived again and again from many controller endpoints, and every copy named `pfcloud[.]top:8080`. We did not observe a completed enrollment or any brokered traffic.

### Who did the attack commands target?

Most orders named at least one individual IPv4 address, and 85% of those included an address geolocated to mainland China or Hong Kong: about two thirds included mainland China, a quarter Hong Kong, and some both. The rest specified only address ranges, often a hundred or more apiece.

Most destinations were fleeting: 2,106 of the 2,402 individual addresses appeared on a single UTC date. One list lived rent free in the tasking for two days: on 2 and 3 November, order after order named the same three addresses, in Hong Kong, Singapore and Vietnam, every one of them on TCP port 7137.

## Before the crypto: the plaintext generation

MidBot is older than any of the builds above. [Hybrid Analysis](https://hybrid-analysis.com/) held all 80 files that VirusTotal links to the plaintext generation’s domains: 77 builds, every one matching our plaintext-generation rule, and 3 loader scripts. The earliest build, `36d7bd7a…` for MIPS, was first submitted to VirusTotal on 31 October 2025. The one we found first, `85887405…`, is a point on that line: from 13 to 15 December 2025, a React2Shell (CVE-2025-55182) staging server at `51.81.104[.]115`, [documented by CloudSEK](https://www.cloudsek.com/blog/rondodox-botnet-weaponizes-react2shell), served it as `/nuts/x86`. Others met it first (see [Older work](#older-work)). It is MidBot without most of what this report has described so far: no X25519, no signatures, no DHT, no relay. What remains is the skeleton, and the skeleton is recognizably the same animal. It even carries MidBot’s startup line, `wow i guess im finna bridge now`, a promise the builds we hold do not keep until April 2026, when they gain proxy commands.

| First seen (VirusTotal) | C2 domains | Vectors | What changed |
|---|---:|---|---|
| 31 Oct to 3 Nov 2025 | 3 (three of the December five) | 0 to 7, 9 | Shell, reverse shell, terminate; host information in 11, then 12 fields |
| 13 Dec 2025 (`85887405`) | 5 | 0 to 10 | Adds reboot and option keys 28 and 30 to 33 |
| 24 Apr 2026 | 8 | 0 to 11 | Adds proxy start, stop and update, option keys 24 and 34 to 36, and two more host-information fields |
| 26 Jun to 2 Aug 2026 | 7 to 9 | 0 to 11 | New domain lists, in two variants |
| 19 to 20 Jul 2026 (transitional) | Not decoded | 0 to 19 | Plaintext transport plus the DHT fallback (October key), masked DNS and option keys to 62, but not 46 |

The vectors are registered in the same order in every build, which reads as one code base growing rather than a family of forks. The 12-vector builds submitted on 22 July and 2 August overlap them: parallel lines, or late submissions. Encryption, the pinned server key, `six_sayven` and option 46 arrive in October. The June 2026 loaders fetch `/n2/<arch>`, the path the authenticated builds are served from, from `51.81.104[.]123`, next door to the server that served `85887405`, and from `162.248.101[.]153`, and launch the bot with the tags `telnet` and `asusrt`. The second fits [CNCERT’s](https://www.secrss.com/articles/95215) report of ASUS router exploitation; the scripts carry no exploit of their own.

The bot speaks plain, length-framed TCP on ports 23, 80, 123, 8080 and 25565 to its hardcoded domains, five of them in the December build: `squibblypuff[.]asia`, `flibberwock[.]cfd`, `druzya-iz-kartonnoy-korobki[.]christmas`, `jaffacakes118-is-a-stupid-n*****[.]online` and `iiillillilliiliilllliilllililiillillililiiliillilliiiiiliiillli[.]cyou`. One name contains a slur; we redact it here and give it in full only in [domains.csv](iocs/domains.csv), so that it can be blocked. Later builds add names in the same register, among them `ddos[.]lat` (subtlety is not a theme) from April 2026 and, from June, `n*****servers[.]xyz`, the parent of the authenticated builds’ discovery name `namecheat.n*****servers[.]xyz`: one more thread between the generations. The bot resolves its names itself against `8.8.8.8`, and nothing masks the answers. For once, the address a resolver logs is the address the bot dials.

### Same opcodes, new envelope

| Function | Plaintext (December 2025) | Authenticated (October 2026 onward) |
|---|---|---|
| Transport | Two-byte big-endian length frames, at most 1,024 bytes, nothing encrypted or authenticated; `00 00` keepalive every 10 s | The same framing under XChaCha20-Poly1305 with a pinned Ed25519 server key; `00 00` keepalive |
| Identity assignment | Bot sends `23 7f 6e 81`; server answers `23 7f 6e 81` + a 36-character UUID string | `23 7f 6e 81` + 16-byte token |
| Later connections | `24 4e 32 01`, one-second pause, then a length byte and the launch tag and assigned name between pipes | Tag and token |
| Shell, reverse shell, reboot, exit | `04 03 02 01`, `05 04 03 02`, `98 98 98 98`, `99 99 99 99` | The same four |
| Host information | `85 8f 8a 8a`, answered unframed with `99 22 11 52` + 12 pipe-terminated fields | `db 12 34 56`, answered with 16 fields |
| Flood order | Every frame is also parsed as a Mirai-layout body; vectors 0 to 10 | `81 28 43 33` + the same body layout; vectors 0 to 19 |
| TCP proxy | None | `59 18 29 22`, `14 72 73 77`, `58 13 77 22` |

Five arbitrary four-byte opcodes survived the move with their meanings intact, and two authors do not arrive at the same five by coincidence. The unpacked x86-64 build 113 (`9f6426fd…`) still tests for the first of them: `cmp dword [rax], 0x816e7f23`, which is `23 7f 6e 81` read little-endian.

### What it executes

`04 03 02 01` hands the rest of the frame to `system()`. `05 04 03 02`, followed by `ip|port`, forks, connects out, duplicates the socket onto standard input, output and error, and runs `/bin/bash`, `/bin/ash` or `/bin/sh`. That is a reverse shell for whoever holds the controller, and in this generation nothing checks who that is.

There is no flood opcode. Every frame, whatever its first four bytes, also goes through a Mirai-style `attack_parse`, so the bot treats anything it is sent as a possible flood order and lets the parser decide. The December build implements vectors 0 to 10, and its option keys include 26, 27, 28, 30 and 31, which are MidBot’s additions rather than Mirai’s. The April 2026 builds added vector 11 and options 24 and 34 to 36, and the July transitional builds vectors 12 to 19; option 46 has been seen only in authenticated builds.

### One order stream, two generations

Our records of this channel before October are sparse, so the dates say when we saw something, not when it began: the earliest orders we hold arrived in April 2026 over `druzya-iz-kartonnoy-korobki[.]christmas:8080`, and `156.246.90[.]214` and `178.83.206[.]213`, in the domains’ DNS answers by April and July respectively, both later answered MidBot’s authenticated handshake. From September until the afternoon of 29 October, the frames we recorded on this channel held nothing but name assignments and host-information requests.

Then, on 29 October, the day after we first captured the authenticated generation, came the first attack bodies we had recorded on this channel since April. About eight hours later the authenticated generation received its first recorded order, and it matched a plaintext-channel body byte for byte. From that first order until 17 November, 1,746 of the 1,750 distinct bodies the authenticated generation received also reached the plaintext channel. Over the whole window to 27 November, 2,175 of 3,416 did, 1,636 of them in the same second; nearly all of the shortfall falls on 26 and 27 November, when we recorded almost nothing on the plaintext channel. (Bodies from before 17 November were decoded retroactively from the recorded bytes.) In all, the plaintext channel carried 8,117 distinct attack bodies over the window. Two operators do not independently choose the same orders two thousand times, most of them to the second.

From 29 October to 5 November, the plaintext controllers sent MidBot’s proxy-start order, `59 18 29 22`, naming `pfcloud[.]top:8080`: the same [relay broker](#what-the-orders-asked-for) the authenticated generation was being told to dial that week. The December build has no handler for that order, but every plaintext build since April 2026 does. The same channel also carried vectors 12 to 19, which plaintext-protocol builds have handled since July, and option 46, on nearly every body, which only authenticated builds handle. Older builds receive orders they cannot fully carry out, and option 46 suggests the orders are composed for the newest bots.

The plain reading is one dispatcher addressing both generations of its own bots, each in the dialect it understands. The plaintext channel was never retired: a simulcast, if anyone still says simulcast. On 28 November, more than a year after the earliest build we hold, it was still carrying orders.

## MidBot and RondoDox compared

We initially filed the plaintext build under RondoDox, which made MidBot appear to share a startup line and two controller addresses with it. CloudSEK attributed the React2Shell campaign on `51.81.104[.]115` to RondoDox, and [Bitsight](https://www.bitsight.com/blog/cve-2025-55182-analysis-of-react2shell-exploitations) attributed the same `/nuts/` deliveries to InfectedSlurs; both called the payload Mirai or a variant. Those campaign attributions stand. Our addition concerns the payload, `/nuts/x86`, which for the reasons in the previous section we read as an early MidBot. MidBot was quoting itself, and the two shared addresses are its own older controllers.

What remains is a comparison. [FortiGuard reported RondoDox in July 2025](https://www.fortinet.com/blog/threat-research/rondobox-unveiled-breaking-down-a-botnet-threat), and [Bitsight studied its infrastructure](https://www.bitsight.com/blog/rondodox-botnet-infrastructure-analysis) in March 2026. A rondo keeps returning to its theme, and RondoDox’s theme is reach: more exploits, and more ways to earn from each foothold. MidBot spends its effort on not being impersonated and on finding its way home.

| | RondoDox | MidBot |
|---|---|---|
| Getting in | Exploits at scale. Bitsight counted 174 exploits, 148 of them mapped to CVEs, between May 2025 and February 2026. FortiGuard’s first report already included TBK DVRs. | No scanner or exploit code in the bot. CNCERT reports exploitation of ASUS router and Realtek SDK flaws (CVE-2024-3912, CVE-2021-35394). |
| Staying in | Init scripts, `inittab` and crontab entries (FortiGuard). | No persistence found. |
| Side income | An XMRig miner, per Bitsight and in July builds we examined. | No miner found. It has a TCP relay and a proxy broker order. |
| Finding C2 | Hardcoded addresses, decoded with the key `rondo` (FortiGuard). | XOR-masked DNS answers, plus a signed DHT record as a fallback. The plaintext generation hardcoded three to nine domains, depending on the build. |
| C2 channel | Newline-delimited text commands. Nothing authenticates the server. | X25519 and XChaCha20-Poly1305 with a pinned Ed25519 server key. The plaintext generation used length-framed binary TCP that authenticated nothing either. |
| Port 443 | On the 2026 controllers we examined, a TLS proxy for the miner. Commands arrive on 8443. | The C2 protocol, alongside 2222, 3389, 6379 and 8443. |
| Launch tag | Named for the delivery exploit, such as `lblink.<arch>` or `fortinet.<arch>`. | `box`. |
| Whom it targets, 29 Oct to 27 Nov | 1,213 target addresses: US 41%, Brazil 9%, Germany 9%. AWS 17%, OVH 11%, Cloudflare 9%, Google 8%. | 4,316 target addresses across both generations: China 65%, Hong Kong 15%, US 9%, Japan 4%. Tencent 17%, China Telecom 14%, Alibaba 14%, China Unicom 5%. |
| Which ports, for how long | No port (GRE, ICMP and raw floods) for 45% of targets, then 80, 22, 25565 and 443. 57% of commands ask for 31 to 60 s and 21% for 30 s or less. | Port 80 for 44% of targets and 443 for 28%. 92% of commands ask for 31 to 60 s; the median is 60. |

Neither family uses 443 for HTTPS: RondoDox mines through it, and MidBot talks through it. RondoDox has changed across a year of builds, so its column mixes FortiGuard’s 2025 sample, Bitsight’s 2026 survey and the builds we examined; [our RondoDox report](../rondodox/report.md) covers those builds and its 2026 controllers. Both touch surveillance recorders, as most IoT botnets do; we do not count that as a link.

The targets keep the two apart as well. From 29 October to 27 November, only 18 of 5,511 target addresses were named by both families, and only 5 of those on the same day; at a coarser grain, 31 of 3,149 `/24` prefixes and 41 of 481 networks. Eighteen hosts in a month is what coincidence looks like; MidBot’s own two generations received 2,175 byte-identical orders in the same month.

## Older work

MidBot did not invent either of its doors. Encoded DNS answers are not a new idea: [Fejrskov et al.](https://doi.org/10.1109/CNS53000.2021.9705029) examined C2 addresses encrypted in DNS records at IEEE CNS 2021. [Pkarr](https://pubky.github.io/pkarr/) publishes signed DNS packets as BEP-44 items for legitimate clients. Among malware, [360 Netlab’s Mozi analysis](https://blog.netlab.360.com/mozi-another-botnet-using-dht/) documented signed configuration distributed peer to peer in 2019, and [Lumen’s KadNap research](https://www.lumen.com/blog/en-us/silence-hops-kadnap-botnet) documented DHT discovery of a separate C2.

The plaintext builds had been seen before. On 10 December 2025, [Hunt.io](https://hunt.io/blog/react2shell-cve-2025-55182-nextjs-nodejs-rce) quoted the startup line from a React2Shell victim’s logs, reading it as output of a public exploit; we read it as the bot’s own banner. On 18 December, Bitsight [listed](https://github.com/bitsight-research/threat_research/blob/main/react2shell_exploits/infectedslurs.csv) `flibberwock[.]cfd` and the long `.cyou` name as C2. On 2 March 2026, [a VirusTotal collection by alex_hossu](https://www.virustotal.com/gui/collection/db87e6700bed466bc68b2912ada20267073301ba41a7fc083e33c388e9780bf6) decoded `85887405`’s domains and its host-information exchange. From late May, botnetkiller reported the loader URLs, several plaintext domains and both shared controller addresses to abuse.ch as Mirai. In July, [proshiba’s provisional “signed DHT bot” write-up](https://github.com/proshiba/AI-security-analysis/tree/main/analysis-results/malware/signed-dht-bot) first described the transitional builds, which pair this generation’s banner, ports and framing with a signed BEP-44 record. We confirm that reading; the record’s key is the October builds’ key.

Our [29 October disclosure](https://infosec.exchange/@deepfield/117525215025115653) named MidBot, published the x86-64 hash and described both discovery paths. On 3 November, [@graph_worlok independently reported](https://infosec.exchange/@graph_worlok/117553070985351481) collecting three builds across 15 architectures; we have not matched those builds to ours. On 6 November [the same researcher traced](https://infosec.exchange/@graph_worlok/117570121896955832) one delivery route to an unpublished flaw in the Easydisc discovery protocol of Ruijie Reyee routers, naming the family geico after a loader tag.

## What the binary cannot tell us

Much of MidBot can be read out of its binaries, and by now much of it has been, by the researchers above and by us. What this report adds is the thread from the plaintext builds to the authenticated generation, a year of lineage, the shared order stream, and the part a binary cannot tell us: who answered, and what they said. For a bot called MidBot, that is not nothing.

## Feedback

We welcome corrections, additional IoCs, and other feedback. Reach us on Mastodon at [@deepfield@infosec.exchange](https://infosec.exchange/@deepfield/).
