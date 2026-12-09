-- Desktop launcher: starts the stream, shows the TV address, stops on close.
property appDir : "__APP_DIR__"

on run
	set fitMsg to "Mac ekranı TV'ye nasıl otursun?" & return & return & ¬
		"Kırp: ortadaki 16:9 kısım, tam ekran video için en iyisi (menü çubuğu ve Dock görünmez)." & return & ¬
		"Sığdır: bütün ekran, TV'de yanlarda siyah kenar." & return & ¬
		"Ger: bütün ekran, TV'yi doldurur ama biraz basık."
	set fitChoice to button returned of (display dialog fitMsg buttons {"Ger", "Sığdır", "Kırp"} default button "Kırp" with title "TV Yayını" with icon note)
	if fitChoice is "Ger" then
		set fitMode to "ger"
	else if fitChoice is "Sığdır" then
		set fitMode to "sigdir"
	else
		set fitMode to "kirp"
	end if
	set tvAddress to do shell script quoted form of (appDir & "/baslat.sh") & " " & fitMode
	set msg to "Yayın açık." & return & return & ¬
		"TV'nin tarayıcısında şu adrese gir:" & return & ¬
		"http://" & tvAddress & ":8000" & return & return & ¬
		"Görüntü gelince kumandada OK = tam ekran." & return & ¬
		"Görüntü ve ses TV'ye yaklaşık 7 saniye gecikmeyle gider."
	try
		display dialog msg buttons {"Yayını Kapat"} default button 1 with title "TV Yayını" with icon note
	end try
	stopStream()
end run

on quit
	stopStream()
	continue quit
end quit

on stopStream()
	do shell script quoted form of (appDir & "/durdur.sh")
end stopStream
