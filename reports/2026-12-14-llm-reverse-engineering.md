# Reverse engineering malware with LLMs: trust but validate

**Chinni Tadivaka (Comcast Threat Research Lab), Thomas Burnette (Spectrum), and Nokia Deepfield ERT**

**First published: 2026-12-14**

## Executive summary

As DDoS-for-hire operators and residential-proxy networks continued to evolve their malware, infrastructure, and command-and-control methods, our joint research team set out to determine whether large language models (LLMs) could help accelerate the reverse-engineering process while neither compromising the accuracy needed for defensive action nor blocking legitimate traffic.

The investigation covered an interconnected ecosystem of DDoS-for-hire botnets, residential-proxy networks, and compromised consumer devices. The malware families used [DNS TXT records](../datasurge/), [DNS-over-HTTPS](../jackskid/), [blockchain-based controller discovery](../vibenet/), encrypted binary protocols, and traditional command-and-control designs. New malware releases frequently changed configurations, protocol details, infrastructure, and attack capabilities.

We used LLMs to accelerate the first-pass analysis of decompiled code and help convert candidate interpretations into testable implementations. The team treated each output as a hypothesis rather than a conclusion, validating results through protocol reconstruction, custom clients, malware emulation, byte-level comparison, captured network data, and observable controller behavior. **This workflow dramatically shortened the path from acquiring a changed malware build to understanding its behavior and updating defenses.**

In one case, a new build changed its configuration protection, controller-address concealment, encrypted command-and-control channel, port, and attack functionality. The team analyzed the changes, updated its client, validated the protocol against the new controller, and added the command-and-control channel to a feed used by networks to block the traffic. **Work that previously required days of reverse-engineering work was completed within hours, enabling defenses to be updated much sooner.**

The broader result was an applied research method that helped a small team maintain technical continuity across dozens of related malware families and residential-proxy infrastructure, accelerate investigation, and produce validated intelligence for DDoS mitigation. **While LLMs aided greatly in creating testable builds, human reverse-engineering expertise remained essential for selecting tests, interpreting failures, and deciding when evidence was sufficient for operational use.**

## How the workflow turned compiled malware into testable behavior

Malware analysts usually work without source code. A compiled binary contains processor instructions rather than the original function names, variable names, comments, and program structure. A decompiler reconstructs a higher-level representation, but variable names are generated, control flow can be imperfect, and function purpose must often be inferred from operations and context.

Analysts use this output to determine how a sample stores and decodes its configuration, locates its controller, derives session keys, frames messages, represents commands, and implements attack behavior.

In this research, we found that LLMs could help explain unfamiliar decompiled functions, identify likely cryptographic and network-processing routines, and translate candidate logic into analysis code. Some interpretations accelerated implementation. Others were internally consistent but incompatible with the binary's behavior. Fluency and technical terminology did not inherently establish correctness.

Our workflow converted interpretations into executable tests. Depending on the question, validation came from [running the malware's own code in an emulator](../rondodox/), comparing bytes on the wire, reproducing the protocol in a client, or testing behavior against observed infrastructure.

## Mapping an evolving threat ecosystem

The investigation required more than analyzing malware families independently. Researchers had to preserve the relationships among DDoS-for-hire botnets, residential-proxy networks, and command-and-control infrastructure as each component changed. Our earlier research documented:

1. [Relationships among several botnets](2026-03-20-aisuru-ecosystem.md)
2. [The development of one family into a persistent TV-box botnet](https://corporate.comcast.com/stories/reverse-engineering-jackskid-from-bare-bones-mirai-fork-to-persistent-tv-box-botnet)
3. [Residential-proxy activity associated with the same broader operator ecosystem](2026-07-24-jackskid-residential-proxy-upnp.md)
4. [Localhost as an attack multiplier: ResProxy co-infection and lateral expansion](https://corporate.comcast.com/press/releases/localhost-as-an-attack-multiplier-resproxy-co-infection-and-lateral-expansion)

Our current analysis built on previous work to connect malware behavior on [Android TV boxes](../katana/), [home routers](../trees4sale/), and other consumer devices with residential proxy network infrastructure. It also had to accommodate families that used different discovery and communication methods, including DNS TXT records, DNS-over-HTTPS, public blockchain-based resolution, encrypted custom protocols, and conventional botnet architectures.

The central analytical challenge was determining which observations remained relevant as families, releases, protocols, and infrastructure changed in parallel. A single sample could involve compiler artifacts, obfuscation, configuration encoding, controller resolution, cryptographic routines, message framing, command identifiers, attack parameters, and infrastructure relationships. Treating those findings as connected evidence rather than isolated details allowed the team to test new behavior against what was already known.

DDoS botnet operators released new builds, modified fields, moved infrastructure, introduced commands, and also removed some functionality. Retaining prior protocol details, raw observations, and implementation history meant that evidence from one release could explain later behavior or reveal shared implementation choices. LLMs were used to help organize and compare that record; analysts determined whether the apparent connection held through code execution, protocol interaction, or captured network evidence.

## Validating command-and-control behavior

One of the most useful validation methods was implementing a client that communicated with the command-and-control server in the same way as the malware.

We used LLMs to help interpret the decompiled logic, produce candidate implementations, and build clients that reproduced the relevant protocol behavior, including:

- Registration-message construction
- Session-key calculation
- Encryption and decryption
- Message headers and lengths
- Command identifiers and field encoding
- Controller-response parsing

Interaction with observed infrastructure provided a direct compatibility test. Successful registration and successful parsing of the response supported the implemented protocol behavior. Rejected connections, corrupted responses, or parsing failures showed where further analysis was needed.

A failed interaction could direct attention toward key derivation, message framing, encryption, field representation, or the operational state of the controller. Successful communication was also interpreted within limits: it validated the implemented portion of the protocol, not every conclusion about the malware family.

## Case study: a late-Friday DDoS malware release and rapid mitigation

Comcast monitors outbound DDoS traffic to maintain the health and security of its network. Late on a Friday in July 2026, a botnet operator released a substantially changed malware build. It changed the method used to protect its configuration, moved command-and-control traffic behind encryption on a new port, changed how it concealed the controller address, and implemented a web-flooding attack in a command slot that had previously been unused.

We analyzed the new configuration and protocol behavior. LLMs were used to help identify candidate implementations for the changed configuration handling and controller-address logic. Analysts extracted the updated protocol and rebuilt the client to communicate with it.

By Friday evening, the rebuilt client was registering with the new controller and receiving commands. The team added the changed command-and-control channel to a feed used by networks to block the traffic. The workflow reduced an investigation that previously could have taken days to a matter of hours, allowing mitigation intelligence to be updated while the release was still new.

The operational benefit came from connecting analysis directly to validation and defensive action: decompiled code became a testable protocol implementation, live controller behavior verified that implementation, and the validated command-and-control information supported traffic blocking. Preserving that evidence across releases also allowed the team to recognize changes that were not visible in any single build.

## Maintaining continuity across releases

A functioning protocol client and a retained history of observations made it possible to compare controller activity with the functionality present in available binaries.

In one case, a build introduced a module that scanned and attempted to compromise additional devices. A later build, released approximately two and a half hours afterward, removed it. Collecting and analyzing both versions allowed the change to be identified as a rapid rollback.

In another case, a client received two command types that could not be explained by the samples available at the time. Researchers retained the raw bytes and labeled the commands as unknown. A later sample implemented the corresponding functionality, showing that controller activity had exposed evidence of the commands before the implementing binary was acquired.

The July release provided a third example. A command slot had remained unused across earlier builds. The historical record allowed analysts to identify its later implementation as a newly introduced capability rather than previously missed behavior.

These findings depended on preserving command identifiers, message formats, raw bytes, configuration fields, client behavior, and implementation status across releases. We used LLMs for retrieval and comparison, while human analysts determined the significance of each change.

## Failure cases that improved the method

The team relied on live-controller and malware-execution tests because plausible interpretations could still be wrong. In each of the following cases, LLM-assisted reverse engineering produced an answer that appeared reasonable and internally consistent. Each error was exposed only by independent evidence from the controller, the raw protocol data, or an emulator running the malware's own code.

### Session-key derivation

For one family, the initial interpretation described session-key derivation as a tidy two-stage process. The implementation matched the apparent structure of the decompiled function, but the binary derived the key in one step.

The client and server calculated different keys, so the client could not maintain the channel and the server rejected the handshake within seconds. Analysts corrected the implementation to match the binary, and the channel came up. The live interaction turned a plausible but incorrect interpretation into a fast, visible failure.

### A byte-level cipher difference

For another family, the reconstructed cipher used a conventional swap between two values. The malware behaved differently when both positions referred to the same location: instead of preserving the value, the operation zeroed a byte.

An encrypt-decrypt round trip passed because the reconstructed implementation was internally consistent. On the wire, however, the difference corrupted several bytes in the bot's opening message, and the controller dropped every connection. The behavior initially resembled an inactive controller rather than an implementation error.

Researchers ran the malware's own cipher logic in an emulator and compared its output byte for byte with the reconstruction. This exposed the collision behavior and allowed the client to be corrected. The case showed that a successful round-trip test does not guarantee compatibility with the malware's actual protocol implementation.

### Ports encoded as decimal text

In a Mirai-derived family, the decompiled logic appeared to represent an attack's target port as a binary numeric value. On the wire, the protocol transmitted the port as decimal text. Both interpretations produced plausible values, so the error was not immediately apparent.

Comparison with the raw controller bytes exposed the representation mismatch. The decoder was updated to treat the field as decimal text. This reinforced the importance of retaining original network data and validating reconstructed types against the wire format.

The pattern was consistent: an interpretation could survive careful review and limited testing while remaining wrong. Reliable conclusions required evidence that the model could not influence: malware execution, raw network data, or the controller's response. The model was a source of testable hypotheses, not the ground truth.

## Where LLMs added value

We found that LLMs were most useful in a bounded role. They accelerated the interpretation of unfamiliar decompiled functions, converted candidate logic into analysis scripts and protocol clients, supported comparisons across releases, and helped preserve analytical context across related malware families and residential-proxy infrastructure. This reduced the effort required to move from an unfamiliar function or changed protocol field to a concrete hypothesis that an analyst could test.

Their larger contribution was turning static-analysis observations into executable artifacts that could be compared with malware execution, captured network data, or live protocol behavior. They also made it easier to revisit earlier findings when a new sample changed a configuration field, command, or implementation detail.

## The required role of the human reverse engineer

Analysts decided which behaviors required validation, what evidence could validate them, whether a failed connection indicated an incorrect implementation or inactive infrastructure, and whether a result was sufficiently supported for operational use. The cipher case showed why that judgment mattered: a dropped connection initially resembled an inactive controller rather than an implementation error, and this necessitated a human eye.

Faster hypothesis generation increased the importance of disciplined review because a larger volume of plausible answers is useful only when incorrect ones can be rejected quickly. The value came from combining machine-assisted analysis with independent technical validation and preserving confirmed findings for comparison across future releases.

## A repeatable analysis loop

The investigation converged on a recurring process:

1. Analyze the binary and reconstruct relevant configuration or protocol behavior with LLM assistance.
2. Convert the reconstruction into executable analysis code or a protocol client.
3. Compare the implementation with malware execution, raw network data, or controller behavior.
4. Investigate discrepancies at the byte, field, function, or protocol level.
5. Retain validated observations for comparison across releases, families, and infrastructure.
6. Use validated indicators to support defensive updates, including blocking command-and-control traffic associated with DDoS activity.

This process increased analytical throughput while preserving explicit verification. It also connected reverse engineering with a practical defensive outcome: reducing the time required to understand changed malware, validating new infrastructure, and updating mitigation intelligence.

## Next steps

As more capable LLMs are released, we have observed improvements in the quality of LLM-assisted reverse engineering, strengthening the initial interpretations and implementations that analysts can test. The second article in this series will discuss our agentic reverse-engineering pipeline in greater detail, including its specialist agents, recovery mechanisms, validation practices, resilience features, and human-in-the-loop design.

Asking a model what a decompiled function does has become a routine part of our work. What has changed is what we do with the answer: we treat it as a hypothesis and turn it into a testable implementation. Depending on the question, validation comes from running the malware's own code in an emulator, comparing bytes on the wire, or testing a reconstructed protocol client against live botnet command-and-control servers. Analysts determine what that evidence establishes and whether the findings are sufficiently supported for operational use. The value lies not in the model's answer alone, but in turning it into validated intelligence that supports timely defensive action.
