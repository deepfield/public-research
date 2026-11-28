// Public rule for MidBot. Registered on YARAify (abuse.ch) as
// deepfield_sixsayven_dht_bot.
// Scan plain or unpacked ELF images: ten of the sixteen builds ship with a
// tampered UPX header (restoring the magic and the header checksum byte lets
// stock `upx -d` unpack them), so matching the packed wrapper alone is a
// different problem.
rule midbot_dht_bot {
    meta:
        description = "MidBot: six_sayven singleton marker and signed BEP-44 DHT resolver"
        author = "Nokia Deepfield ERT"
        date = "2026-10-29"
        family = "MidBot"
        reference = "report.md"
    strings:
        $instance = "six_sayven" ascii
        $alphabet = "ybndrfg8ejkmcpqxot1uwisza345h769" ascii
        $get = "e1:q3:get1:t2:" ascii
        $put = "e1:q3:put1:t2:" ascii
        $signature = "3:seqi%llde3:sig64:" ascii
    condition:
        uint32(0) == 0x464c457f and filesize < 4MB and all of them
}
