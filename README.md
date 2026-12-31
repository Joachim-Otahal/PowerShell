# PowerShell
My miscancellous powershell stuff

## DFS-N-Tools
Enable DFS-N-ABE, Access Based Enumeration, transfer the NTFS ACL settings if possible, and tick the "Set explicit view permissions on the DFS folder" which Microsoft Documentation says: "Not possible using Powershell". I needed it for a mass job, and dfsutil.exe failed in that environment due to complex active directory forest structure. So not much of a choice than to do it using Powershell.

## Jpeg-XL
Tools for mass converting JPEG/PNG (GIF commented out) to .JXL, but only keep the .JXL if the result is smaller and conversion went without errors.

## NTFS-Compression
Use NTFS compression as pure powershell method, without calling compact.exe. Side effect: Can handle unicode and long paths.

## Get-CRC16Modbus.ps1
There are no WORKING Powershell scripts to calculate CRC16 Modbus. So I took an actually correct working C implementation and translated it to powershell.

## Get-PropertiesRecursive.ps1
It will show all properties of an object, with all sub-properties. Output looks like this for the example:

![image](https://github.com/Joachim-Otahal/PowerShell/assets/10100281/5af65eca-224f-48f3-9788-db54277a57b7)

## Get-ProcessRecursive.ps1
Simple script which resturns the process and all child processes of a given -StartPID. If none is given the current PID is used. If recursive-resistant (i.e. does not loop endless on -StartPID 0, which is its own parent/child)

## Get-RemoteCertSqlServer-and-TLSinfo.ps1
Based on Get-SqlServerTlsCertificate.ps1 by https://github.com/jborean93
Extended: Output, optionally, which TLS connection was negotiated. Warn if the DOTNET 2.x and 4.x registry settings to enable TLS 1.2 are not set.
Script contains an example to mass-scan all servers in your AD for the used SQL certificate. Example:

<img width="1083" height="417" alt="image" src="https://github.com/user-attachments/assets/d99c4d02-fe98-4681-939b-786733a47300" />


## Growatt COM3.ps1 ##
Actually WORKING example how to send and receive from serial port with Powershell. Let alone sending and revieving BINARY data. In this case reading the current power and other data from a Growatt 600 MIC using an RS485-to-USB adapter. If your run it from Poertshell ISE it will output the values on screen. Else it will write it in a .CSV file using ";" as delimiter since, well, German Excel.

![image](https://github.com/user-attachments/assets/a0a24d22-c8f6-48e1-b3d1-57cd1cbfb716)

Rant: A lot of serial port examples on the internet are half, and Register-ObjectEvent works in PSIE and manually in shell, but NOT when used in script (most weird powershell bug so far). It is like those people never actually tried to implement it.

## MarsTek Venus E Read RS485 data.ps1 ##
Read Marstek Venus E Data via RS485-2-USB adapter with powershell and get the useful information out of it. Easy to expand.
A big THANK YOU to Duravolt ! https://duravolt.nl/wp-content/uploads/Duravolt-Plug-in-Battery-Modbus.pdf

UPDATE two days later (15th May 2025): Internet was disconnected for five minutes, router reboot, and that Marstek Venus E lost all its config, no more connected to WLAN, cannot see Shelly 3 EM pro any more, and not visible in the App. So I had to add the control how much to charge from grid or pump into the grid in my control script RIGHT ABOUT NOW. The examples in the powershell script here now include controlling that. Did not expect this to be needed so soon. BTW: As of 3rd June 2025 the Android app is still buggy and cannot find the Venus on some Android phones, even though the Android OS itself, even all my Windows machines, sees the Venus listed in the Bluetooth environment.
UPDATE August 2025: Marstek updated the firmware and Android software, works now, but it is too late. Won't change back from manual control.

![image](https://github.com/user-attachments/assets/c2a51937-2865-4633-ad3c-d4ff62e3ebf7)
![IMG_20250602_160521_1 RS485 2 USB](https://github.com/user-attachments/assets/22e52db1-64ec-4df6-89e0-53f7491d67cb)

## Mark-From-Web Zone.Identifier Internet Streams removal recursive.ps1.cmd ##
This removes the "mark from web" recursive. Drag and drop the file or directory on it. If you start it without options it will ask whether to install in "Send To", which of course you can abort / deny.

## NTLMv1 SMB1 detailed audit and logging.ps1
This activates detailled SMB1 and NTLM auditing/logging AND analyzes the eventlogs with appriopriate methods to get what needed. Requires at least Server 2012 with Powershell 5.1 and current updates.
On subsequent runs it only analyzes the event logs when auditing/logging. Reports saved as .CSV on Desktop. Default delimiter is ";" for Germany, edit the script if you need it different.
#### NTLMv1 SMB1 detailed audit and logging Scheduled Task export from Server 2022.xml
Task scheduler -> import. For a daily report, expecially on busy domain controllers where the security log does not span several weeks.

## Powershell ISE LiteralPath bug since Server 2022 and Windows 11 - WORKAROUND.ps1
There is this very annoying bug in Powershell_ISE since Server 2022 and Windows 11 21h2:

<img width="782" height="595" alt="image" src="https://github.com/user-attachments/assets/8283fa3a-8566-4af8-809d-257acdcffe76" />


As you can see: It works in a real shell. I cannot install Visual Studio and other things on customers servers just to work around this bug. We, the admins, still have to rely on Powershell_ISE.
Run that script, and then you will have working -LiteralPath back.


<img width="903" height="630" alt="image" src="https://github.com/user-attachments/assets/8cff3473-69fd-4f69-b02b-3295c2151ae0" />

## Test-Ping-ps1
This is a ping in pure powershell. I needed something "faster than Test-Netconnection". It sends, by default, four pings within 800 ms, really only pings, and then gives up. You can change the TTL, Timeout and Retry settings with -TTL -TimeOut and -Retry.

## Test-TCP and Test-UDP faster.ps1
UDP Ping and TCP ping. There is no non-problematic windows UDP Ping tool out there which is not flagged by AVs since those old tools are not bug free. Default Test-Netconnection is way too slow to be useful in some situations, therefore Test-TCP, and does no UDP testing, therefore Test-UDP.
Written and posted here since I had to test, or better, prove various intermittent UDP failures due to a weird firewall appliance behaviour.
Test-UDP has a predefined -Service option for DNS, SNMP, NTP and Kerberos, sending meaningful request data to get an actual response. If no option given it tests google DNS. If you have a test case for something else, you can use it too, the tools are pretty much "the source speaks for itself". Please give feedback if you have a new test-case with your example data to force a response.

![grafik](https://github.com/user-attachments/assets/996d8103-7595-4a1e-9d5b-cc66a0cc0fdf)

## Transform-ImageColor.ps1
Invert and/or transform image or picture color in powershell, the fast way. The examples I found for "Powershell Invert Image" or "DOTNET invert image" did it pixel by pixel. Which is VERY slow.
So I dug around, found the much faster way to do it in DOTNET, added gamma correction since I needed it for my case, and used it in Powershell. And then "Well, why not publishing it, maybe others need it too?".
Input can be either a filename or a [System.Drawing.Bitmap] which you just created in Powershell. Output is either a file you suply, or a [System.Drawing.Bitmap]

Example: Left part is the original, right part is the inverted darkened which is then set as my non-intrusive Windows background wallpaper.

![Transform-ImageColor-Example](https://github.com/user-attachments/assets/19e6842c-4b5f-49d6-965b-9caaad9b9f0a)

## WakeOnLAN.ps1
Actually working (tested with PS 5.1 on Server 2022 and Windows 11) example for Wake On LAN in pure powershell. Skips unconfigured adapters and does a correct broadcast address calculation in contrast to many other examples I found on the net + works on IPv6 as well.

## Server2025-and-Server2022-dedup-corruption-repo-test.ps1
This is a very simple script to force the deduplication-corruption bug in nested-VM scenarios with Server 2022 and Server 2025 (Server 2019 is fine). Currently it cannot force that error eny more, but the original issue is still there.
Refer to this thread for more details: https://techcommunity.microsoft.com/t5/windows-server-insiders/nested-v-dedup-corruption-26100-1742-and-insider-26296-5001-and/m-p/4263322
