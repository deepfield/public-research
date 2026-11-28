# MidBot

## Overview

MidBot is our label for a Linux DDoS and TCP-relay bot. Alias: VeilDHT ([CNCERT](https://www.secrss.com/articles/95215); [NSFOCUS](https://nsfocusglobal.com/risk-alert-widespread-propagation-of-the-emerging-veildht-botnet/)). [HoneyLabs](https://honeylabs.net/payloads) supplied the initial binary. Our [29 October disclosure](https://infosec.exchange/@deepfield/117525215025115653) described its encoded DNS answers and signed BitTorrent DHT fallback. We later saw signed DHT records, but no authenticated C2 connection from the addresses they named. An earlier plaintext generation, with builds from 31 October 2025 to August 2026 (samples from Hybrid Analysis), uses the same dispatcher opcodes without the cryptography; transitional builds from July 2026 already carry the signed DHT fallback, and from at least 29 October 2026 its controllers were delivering the same orders as the authenticated ones.

## Report

The full analysis is [**MidBot: the spare key is in the DHT**](report.md). It covers how the bot finds its controllers, [whom the attack commands targeted](report.md#who-did-the-attack-commands-target), [hosting providers and relay turnover](report.md#a-stable-core-a-changing-relay-list), [the DVR evidence](report.md#cameras-or-recorders), [the plaintext generation](report.md#before-the-crypto-the-plaintext-generation), [how it compares with RondoDox](report.md#midbot-and-rondodox-compared), and [prior research](report.md#older-work).

## Technical summary

- **Builds:** authenticated builds 111 (28 October 2026), 113, 115 and 116 (13 November) for 16 Linux architectures, including m68k, SH4 and Xtensa; plaintext predecessors from 31 October 2025 and transitional builds from July 2026
- **C2 discovery:** DNS A answers XOR-masked with `a3 d7 f4 8e`; fallback to a signed BEP-44 mutable item in the BitTorrent DHT, verified with its own Ed25519 key
- **C2 channel:** X25519 and XChaCha20-Poly1305 with a pinned Ed25519 server key on ports 443, 2222, 3389, 6379 and 8443; the plaintext generation uses length-framed TCP on ports 23, 80, 123, 8080 and 25565
- **Capabilities:** 20 Mirai-style flood methods, shell and reverse shell, a TCP relay (from build 113) and a proxy-broker order
- **Propagation:** no scanner in the bot; CNCERT reports exploitation of ASUS routers (CVE-2024-3912) and the Realtek Jungle SDK (CVE-2021-35394)
- **Controllers:** 2,391 addresses answered as controllers from 29 October to 28 November 2026, mostly subscriber lines in Taiwan and South Korea acting as relays, plus eight primaries, one per hosting network
- **Targeting:** 65% of target addresses in mainland China, mostly web ports, for about a minute at a time
- **One order stream:** the plaintext and authenticated generations received 2,175 byte-identical orders in the same month

## Indicators

The [`iocs/`](iocs/) directory contains machine-readable indicators in CSV format (raw, not defanged). Some domain names are crude or hateful, and one names a real person; they are reproduced verbatim only so they can be matched and blocked.

| File | Contents |
|---|---|
| [domains.csv](iocs/domains.csv) | 17 discovery domains across the authenticated builds, the relay broker, and 13 plaintext-generation C2 domains |
| [ips.csv](iocs/ips.csv) | Delivery hosts (the October 2026 /n2/ host, the December 2025 staging server and the two June 2026 plaintext loader hosts), authenticated C2 IPs/ports (two also plaintext-generation controllers), relay broker |
| [hashes.csv](iocs/hashes.csv) | Five plaintext builds (31 October 2025, December 2025, April 2026, July 2026, August 2026), four July 2026 transitional builds (plaintext transport with the DHT fallback), the October 2026 authenticated samples (builds 111 and 113), the 1 November set of 16 (build 115), and three confirmed build 116 samples |
| [keys.csv](iocs/keys.csv) | Config constants, four-byte DNS mask, DHT public key and item target, and pinned C2 server key |

The IP indicators are dated observations, not a standing blocklist. Keep the two Ed25519 verification keys in `keys.csv` apart: one signs the DHT record, the other authenticates the C2 servers. Raw DNS answers for the discovery domains are XOR-masked decoys, not C2 addresses, and the public DHT bootstrap services the bot uses are shared, legitimate infrastructure, not indicators.

Detection rule: [`detection/midbot_dht_bot.yar`](detection/midbot_dht_bot.yar) (registered on abuse.ch as `deepfield_sixsayven_dht_bot`). It requires `six_sayven`, so it matches the authenticated builds only: the plaintext builds have no DHT code, and the July 2026 transitional builds have DHT code but no `six_sayven`.
