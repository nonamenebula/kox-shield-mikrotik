# Optional RouterOS 7.20+ module. No changes to existing third-party DoH.
:local previous [/ip/dns/get use-doh-server]
:local verify [/ip/dns/get verify-doh-cert]
:if ([:len $previous] != 0) do={ :error "A DoH server is already configured" }
:if ([:len [/system/script/find where name="kox-dns-restore"]] > 0) do={ :error "Run kox-dns-restore first" }
:if ([:len [/system/scheduler/find where name="kox-dns-watch"]] > 0) do={ :error "kox-dns-watch exists" }
:if ([:len [/system/script/find where name="kox-dns-check"]] > 0) do={ :error "kox-dns-check exists" }
:local verifyText "no"
:if ($verify) do={ :set verifyText "yes" }
/system/script/add name=kox-dns-restore policy=read,write,test source=("/ip/dns/set use-doh-server=\"\" verify-doh-cert=" . $verifyText . "; /ip/dns/cache/flush")
:do {
  /system/script/add name=kox-dns-check policy=read,write,test source={
    :local cf "https://1.1.1.1/dns-query"
    :local gg "https://8.8.8.8/dns-query"
    :local active [/ip/dns/get use-doh-server]
    :if (($active != $cf) && ($active != $gg)) do={ :return }
    :local healthy true
    :do {
      :local a [:resolve domain-name="youtube.com" type=ipv4]
      :local b [:resolve domain-name="whatsapp.com" type=ipv4]
    } on-error={ :set healthy false }
    :if (!$healthy) do={
      :local backup $cf
      :if ($active = $cf) do={ :set backup $gg }
      /ip/dns/set use-doh-server=$backup verify-doh-cert=yes
      /ip/dns/cache/flush
      :do {
        :local c [:resolve domain-name="youtube.com" type=ipv4]
        :local d [:resolve domain-name="whatsapp.com" type=ipv4]
        :log warning "KOX DNS switched to backup DoH"
      } on-error={
        /ip/dns/set use-doh-server=$active verify-doh-cert=yes
        :log error "KOX DNS both providers unavailable"
      }
    }
  }
  /ip/dns/set use-doh-server="https://1.1.1.1/dns-query" verify-doh-cert=yes
  /ip/dns/cache/flush
  /system/script/run kox-dns-check
  :local result [:resolve domain-name="youtube.com" type=ipv4]
  :local resultWa [:resolve domain-name="whatsapp.com" type=ipv4]
  /system/scheduler/add name=kox-dns-watch interval=5m on-event="/system/script/run kox-dns-check" policy=read,write,test
  :put "KOX DNS enabled"
} on-error={
  /system/script/run kox-dns-restore
  /system/script/remove [find where name="kox-dns-check"]
  /system/script/remove [find where name="kox-dns-restore"]
  :error "KOX DNS rolled back. Check time, certificates and DoH connectivity."
}
