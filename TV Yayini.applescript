-- Desktop launcher: starts the stream, shows the TV address, stops on close.
property appDir : "__APP_DIR__"

on run
	set tvAddress to do shell script quoted form of (appDir & "/baslat.sh")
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
