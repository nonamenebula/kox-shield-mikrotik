:if ([:len [/system/script/find where name="kox-dns-restore"]] > 0) do={
  /system/scheduler/remove [find where name="kox-dns-watch"]
  :local current [/ip/dns/get use-doh-server]
  :if (($current = "https://1.1.1.1/dns-query") || ($current = "https://8.8.8.8/dns-query")) do={
    /system/script/run kox-dns-restore
  }
  /system/script/remove [find where name="kox-dns-check"]
  /system/script/remove [find where name="kox-dns-restore"]
}
