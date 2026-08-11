mkdir "C:\Users\%username%\Documents\kanata\"
powershell -c "start-bitstransfer -source https://github.com/jtroo/kanata/releases/download/v1.12.0/windows-binaries-x64.zip -destination .\windows-binaries-x64.zip"
powershell -c "expand-archive -path .\windows-binaries-x64.zip"
move "%cd%\windows-binaries-x64\kanata_windows_gui_winIOv2_x64.exe" "C:\Users\%username%\Documents\kanata\"
move "%cd%\kanata.kbd" "C:\Users\%username%\Documents\kanata\"
schtasks /Create /IT /TN "Kanata" /SC ONLOGON /RL HIGHEST /TR "C:\Users\%username%\Documents\kanata\kanata_windows_gui_winIOv2_x64.exe --cfg C:\Users\%username%\Documents\kanata\kanata.kbd" /F 
schtasks /Run /TN "Kanata"