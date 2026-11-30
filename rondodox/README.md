# RondoDox

## Overview

RondoDox is a multi-architecture Linux/IoT botnet used for DDoS and Monero mining, spread through a long and changing list of device and application exploits. It is also unusually well documented: FortiGuard, Trend Micro, SonicWall, Bitsight, NICTER and others have covered its text command protocol on TCP 8443, its string encryption, its persistence and its miner. This entry covers what is new since NICTER's July 2026 analysis, the most recent public description of the family.

## Report

The full analysis is [**RondoDox: new variations on an old theme**](report.md). It covers [what was already public](report.md#what-was-already-public), [the current command grammar](report.md#the-current-command-grammar), [the 2026 controllers and their mining proxies](report.md#2026-controllers-and-the-mining-proxy), [the latest builds](report.md#the-latest-builds), [two months of tasking](report.md#two-months-of-tasking), [who was targeted](report.md#who-was-targeted), and [what changes from build to build and what does not](report.md#the-theme-and-the-variations).

## Technical summary

- **Builds:** x86-64 builds from 28 June, 8 July and 30 July 2026, and MIPS router builds first seen on 1 September and 9 November 2026; all keep their strings under the multi-step cipher, decrypted here by emulating each build's own decoder
- **C2 channel:** newline-delimited text on TCP 8443, registering as `rondo <tag>.<arch>` and a count; three hardcoded 2026 controllers, one of them (`141.98.10[.]168`) not described before
- **Commands:** `.https`, replacing `.http` in the 30 July build, takes a comma-separated pool of targets sharing one Host value; payload modes grew from 28 to 33 (`r6`, `rdp`, `ts3`, `fivemtcp`, `tls`)
- **Mining:** the XMRig miner, `/bin/softirq`, mines through XMRig TLS proxies on port 443 of the same three controllers, each with XMRig's default self-signed certificate
- **Delivery:** loaders fetch `rondo.N.jpg` per architecture and run the bot with a tag naming the delivering exploit (`fortinet` in July; `tplink`, `asus` and `zyxel` in the router loaders); the current delivery host serves some requests a decoy page
- **Tasking:** over 6,000 distinct commands naming about 2,000 targets from 1 October to 29 November 2026, led by `.udp`, `.tcp` and `.gre`
- **Targeting:** 41% of target addresses in the United States, mostly in large cloud and hosting networks (Amazon and OVHcloud, 12% each), on game-server, web, SSH and VPN ports

## Indicators

The [`iocs/`](iocs/) directory contains machine-readable indicators in CSV format (raw, not defanged; the report defangs them).

| File | Contents |
|---|---|
| [ips.csv](iocs/ips.csv) | `:8443` controllers that tasked our sessions, XMRig mining proxies, payload hosts, and one older C2 port |
| [hashes.csv](iocs/hashes.csv) | Builds and loaders analysed for the report |

The IP indicators are dated observations, not a standing blocklist. `first_seen` is our first observation, not the earliest known use.
