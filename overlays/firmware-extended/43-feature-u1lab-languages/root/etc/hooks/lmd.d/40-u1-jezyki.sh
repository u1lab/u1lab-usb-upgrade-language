# U1LAB · języki ekranu Snapmaker U1 z pendrive'a · (c) 2026 U1LAB
# u1lab: dodatkowe języki z plików językowych. Dołączane przez S90lmd paxx (bez "exit").
# /usr/bin/gui zostaje oryginalny: biblioteka dopisuje się do LD_PRELOAD obok bibliotek paxx.
U1D=/userdata/u1lab/wbudowany; U1J=/userdata/u1lab/jezyki; U1R=/home/lava/resource
U1ID=@ID@
# Zwykłe wyłączanie (np. restart ze strony) przed końcem sprawdzania nie jest awarią: potwierdzam start,
# gdy działa jeden ekran, ma załadowaną bibliotekę i żyje co najmniej 30 s (pętla awarii tego nie spełni).
if [ "$1" = stop ] && [ -f $U1D/proba ]; then
    U1P="$(pidof gui)"
    if [ -n "$U1P" ] && [ "$(echo $U1P | wc -w)" = 1 ] && grep -q u1lang /proc/$U1P/maps 2>/dev/null &&
       [ "$(awk -v s="$(awk '{print $22}' /proc/$U1P/stat)" '{print int($1 - s/100)}' /proc/uptime)" -ge 30 ]; then
        rm -f $U1D/proba; sync; echo "$(date) ekran działał przy wyłączaniu" >> $U1D/dziennik.log
    fi
    unset U1P
fi
if [ "$1" = start ] && mkdir -p $U1D 2>/dev/null; then
    if [ "$(cat $U1D/wersja 2>/dev/null)" != "$U1ID" ]; then   # nowy firmware: stare znaczniki nieważne
        rm -f $U1D/proba $U1D/wylaczony-po-bledzie; echo "$U1ID" > $U1D/wersja
    fi
    if [ -f $U1D/wylaczony ] || [ -f $U1D/wylaczony-po-bledzie ] || [ ! -s $U1J/lista.txt ]; then
        :
    elif grep -q " /usr/bin/gui " /proc/mounts; then           # inny program ekranu (np. HelixScreen)
        echo "$(date) ekran podmieniony: pomijam dodatek" >> $U1D/dziennik.log
    elif [ -f $U1D/proba ]; then                               # poprzedni start niepotwierdzony
        mv -f $U1D/proba $U1D/wylaczony-po-bledzie; sync
        echo "$(date) wyłączam dodatek: poprzedni start niepotwierdzony" >> $U1D/dziennik.log
    elif : > $U1D/proba; then                                  # bez zapisu znacznika nie ładuję
        sync
        U1T="$(printf '\t')"
        while IFS="$U1T" read -r U1K U1N; do                   # pliki języków na swoje miejsce
            case "$U1K" in [a-z][a-z]-[A-Z][A-Z]) ;; *) continue ;; esac
            for U1F in "locales/$U1K.json" "text/exception_$U1K.json"; do
                [ -f "$U1J/$U1F" ] && cp "$U1J/$U1F" "$U1R/$U1F" && chown lava:lava "$U1R/$U1F" && chmod 644 "$U1R/$U1F"
            done
        done < $U1J/lista.txt
        unset U1T U1K U1N U1F
        export LD_PRELOAD="/usr/local/lib/u1lang.so${LD_PRELOAD:+:$LD_PRELOAD}"
        ( trap '' HUP; unset LD_PRELOAD; D=$U1D; sleep 30; ok=0; i=0
          while [ $i -lt 6 ] && [ $ok = 0 ]; do
              a=$(pidof gui); sleep 30
              [ -n "$a" ] && [ "$(echo $a | wc -w)" = 1 ] && [ "$(pidof gui)" = "$a" ] && ok=1
              i=$((i+1))
          done
          if [ $ok = 1 ]; then rm -f $D/proba; sync; echo "$(date) ekran stabilny" >> $D/dziennik.log
          else mv -f $D/proba $D/wylaczony-po-bledzie 2>/dev/null || : > $D/wylaczony-po-bledzie; sync
               echo "$(date) ekran nie wstaje: wyłączam dodatek i restartuję" >> $D/dziennik.log; reboot; fi
        ) >/dev/null 2>&1 </dev/null &
    fi
fi
unset U1D U1J U1R U1ID
