# Originally:
# Copyright: (c) 2023, Jordan Borean (@jborean93) <jborean93@gmail.com>
# MIT License (see LICENSE or https://opensource.org/licenses/MIT)
# "G:\bootcd\powershell\Get-RemoteCertSqlServer-and-TLSinfo.ps1"
# Fixes 2026 Joachim Otahal:
# $sslStream.WriteTimeout and $sslStream.ReadTimout when -StrictEncrypt (:$true)
# and
# [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
# optionally output TWO objects: Certificate AND the ssl connection info (i.e. TLS type etc).
# WARN if DOTNET registry for "strongCrypto" is missing.

# Real world working example:
# 
# $cert = Get-RemoteCertSqlServer -ComputerName SQL1.customer.local -ConnectionType TCP -Verbose -InstanceName MSSQLSERVER
# $cert.NotAfter
# Donnerstag, 15. Oktober 2026 12:06:16
## Might be local time display setting dependent:
# $cert.GetExpirationDateString()
# 2026-10-15 12:10:16
# $cert.NotAfter.ToString("yyyy-MM-dd hh:MM:ss")
# 2026-10-15 12:10:16
#
# nmap -v --script=ssl-cert -p 1433 server.example.com
# Over Verbose:
# nmap -vv -sV --script=ssl-cert -p 1433 server.example.com
# Which ciphers does the other side use?
# nmap --script ssl-enum-ciphers -p 1433 server.example.com
# compare with: SOFTWARE\Policies\Microsoft\Cryptography\Configuration\SSL\00010002

Function Get-RemoteCertSqlServer {
    <#
    # Copyright: (c) 2023, Jordan Borean (@jborean93) <jborean93@gmail.com>
    # MIT License (see LICENSE or https://opensource.org/licenses/MIT)
    
    # Fixes 2026 Joachim Otahal:
    # $sslStream.WriteTimeout and $sslStream.ReadTimout when -StrictEncrypt (:$true)
    # and
    # [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    # optionally output TWO objects: Certificate AND the ssl connection info (i.e. TLS type etc).
    # WARN if DOTNET registry for "strongCrypto" is missing.

    .SYNOPSIS
    Gets the MS SQL X509 Certificate and optionally the used TLS information.

    .DESCRIPTION
    Gets the X509 Certificate that is being used by a remote MS SQL Server. Optionally return the TLS settings used for that connection.
    This certificate contains information like the Subject, SAN entries, expiry and other useful information for debugging purposes.
    The TLS information contains 

    .PARAMETER ComputerName
    The remote MS SQL Server to extract the certificate from.

    .PARAMETER ConnectTimeout
    The timeout, in milliseconds, to wait until the connection was successful, defaults to 5000 (5 seconds).
    If the timeout is reached, the cmdlet will write an error.

    .PARAMETER ConnectionType
    The connection type to use for retrieving the certificate, defaults to SQLBrowser.
    This can be set to SQLBrowser, NamedPipe, or TCP.
    The SQLBrowser option will use the SQL Browser service to find the named pipe or TCP port for the instance requested.
    The SQLBrowser needs access to the UDP port 1434 as well as the NamedPipe or TCP Port that is selected to work.
    The NamedPipe option will connect to the named pipe for the instance requested.
    The NamedPipe will need access to the TCP port 445 to work.
    The TCP option will connect to the TCP port requested.

    .PARAMETER InstanceName
    The MS SQL instance to connect to.
    When used with '-ConnectionType SQLBrowser', it will only connect to the instance that matches this name.
    When used with '-ConnectionType NamedPipe', it will use this instance name to build the named pipe name.
    Set to an empty string to use the first instance found by the SQLBrowser.

    .PARAMETER Port
    The TCP port to use for the connection, defaults to 1433.
    This is only used if '-ConnectionType TCP' is requested.

    .PARAMETER IncludeSSLstreamInfo
    This will return two objects as hashtable: The ['sslStreamInfo'] and ['Certificate'].

    .PARAMETER TlsType
    Select the prefered TLS type to use. Windows, however, can override this. Default is Tls12

    .PARAMETER StrictEncrypt
    Perform strict encryption that was introduced with TDS 8.0 (SQL Server 2022 and newer).
    Strict encryption simplifies the connection process but will only work if the server is new enough to support it.

    .EXAMPLE
    PS> Get-RemoteCertSqlServer -ComputerName sql01
    Gets the certificate of the first instance found on sql01 using the SQL Browser service to find the TCP port or Named Pipe.

    .EXAMPLE
    PS> Get-RemoteCertSqlServer -ComputerName sql01 -Instance MySQLInstance -IncludeSSLstreamInfo
    Gets the certificate and the sslStreamInfo for the instance 'sql01\MySQLInstance' using the SQL Browser service to find the TCP port or Named Pipe.

    .EXAMPLE
    Mass scan a AD network for SQL certificates and show selected information.
    $Computerlist = @()
    $searcher = [adsisearcher]"(&(objectClass=computer)(UserAccountControl=4096)(operatingSystem=*Windows*Server*))" # UserAccountControl = 4096 = Enabled, 4098 = disabled
    $null = $searcher.PropertiesToLoad.Add('SamAccountName')
    $null = $searcher.PropertiesToLoad.Add('DNSHostname')
    $Computerlist += $searcher.FindAll()
    $ComputerList = $Computerlist | Select-Object @{Name="SamAccountName";Expression={$_.Properties.samaccountname[0]}},@{Name="DNSHostname";Expression={$_.Properties.dnshostname[0]}}
    $SQLlist = foreach ($Computer in $Computerlist) {Write-Verbose "$($Computer.DNSHostName)" -Verbose;Get-RemoteCertSqlServer -ComputerName $Computer.DNSHostName -InstanceName MSSQLSERVER -ConnectTimeout 1000 -Silent -IncludeSSLstreamInfo |
        Select-Object @{N="Name";E={$Computer.DNSHostName}},@{N="Subject";E={$_['Certificate'].Subject}},@{N="NotAfter";E={$_['Certificate'].NotAfter}}, @{N="SslProtocol";E={$_['sslStreamInfo'].SslProtocol}}, @{N="CipherAlgorithm";E={$_['sslStreamInfo'].CipherAlgorithm}}, @{N="HashAlgorithm";E={$_['sslStreamInfo'].HashAlgorithm}}}
    $SQLlist | ft
    Name                          Subject                          NotAfter            SslProtocol CipherAlgorithm HashAlgorithm
    ----                          -------                          --------            ----------- --------------- -------------
    AAA-SCCM.customer.local       CN=AAA-SCCM.customer.local       2118-10-20 17:28:17       Tls12          Aes256        Sha384
    AAA-CTXDC01.customer.local    CN=SSL_Self_Signed_Fallback      2056-10-27 15:01:00       Tls12          Aes256        Sha384
    AAA-ARC11.customer.local      CN=SSL_Self_Signed_Fallback      2056-10-28 22:03:23       Tls12          Aes256        Sha384
    AAA-KIS11.customer.local      CN=AAA-KIS11.customer.local      2027-10-27 11:44:44       Tls12          Aes256        Sha384
    AAA-KISLOG11.customer.local   CN=AAA-KISLOG11.customer.local   2027-11-03 11:30:58       Tls12          Aes256        Sha384
    AAA-EPO02.customer.local      CN=SSL_Self_Signed_Fallback      2056-10-28 22:16:05       Tls12          Aes256        Sha384
    AAA-Idefix01.customer.local   CN=AAA-Idefix01.customer.local   2027-11-03 11:01:13       Tls12          Aes256        Sha384
    AAA-SCHNITT02.customer.local  CN=AAA-SCHNITT02.customer.local  2027-11-04 07:05:09       Tls12          Aes256        Sha384
    AAA-AMONDIS.customer.local    CN=SSL_Self_Signed_Fallback      2056-10-28 22:00:17       Tls12          Aes256        Sha384
    AAA-KISSQL2025.customer.local CN=AAA-KISSQL2025.customer.local 2027-10-28 08:24:29       Tls12          Aes128        Sha256

    .EXAMPLE
    PS> Get-RemoteCertSqlServer -ComputerName sql01 -Instance MySQLInstance
    Gets the certificate for the instance 'sql01\MySQLInstance' using the SQL Browser service to find the TCP port or Named Pipe.

    .EXAMPLE
    PS> Get-RemoteCertSqlServer -ComputerName sql01 -Port 65334 -ConnectionType TCP
    Gets the certificate for server sql01 using the TCP port 65334

    .EXAMPLE
    PS> Get-RemoteCertSqlServer -ComputerName sql01 -ConnectionType NamedPipe
    Gets the certificate for the default instance on sql01 using the Named Pipe connection.

    .EXAMPLE
    PS> Get-RemoteCertSqlServer -ComputerName sql01 -InstanceName MySQLInstance -ConnectionType NamedPipe
    Gets the certificate for the instance 'sql01\MySQLInstance' using the Named Pipe connection.

    .EXAMPLE
    PS> $cert = Get-RemoteCertSqlServer -ComputerName sql01
    PS> $certBytes = $cert.Export("Cert")
    PS> $setParams = @{}
    PS> if ($PSVersionTable.PSVersion -lt [Version]'6.0') {
    ...     $setParams.Raw = $true
    ... } else {
    ...     $setParams.AsByteStream = $true
    ... }
    PS> Set-Content -Path sql01.crt -Value $certBytes @setParams
    Gets the certificate for the SQL server sql01 and exports it to a .crt file for use in Windows.

    .OUTPUTS
    System.Security.Cryptography.X509Certificates.X509Certificate2
    This cmdlet will output the X509Certificate2 object retrieved from the server.
    If -IncludeSSLstreamInfo was used:
    ['Certificate']System.Security.Cryptography.X509Certificates.X509Certificate2
    ['sslStreamInfo']System.Net.Security.SslStream

    .NOTES
    Run with -Verbose to get a better understanding of how this cmdlet connects to the MS SQL server.
    A warning will be emitted if the remote certificate is not trusted and it will try to include the reasons why.
    #>
    [OutputType([System.Security.Cryptography.X509Certificates.X509Certificate2])]
    param (
        [Parameter(Mandatory)][string]$ComputerName,
        [Parameter()][int]$ConnectTimeout = 5000,
        [Parameter()][ValidateSet("SQLBrowser", "TCP", "NamedPipe")][string]$ConnectionType = "TCP",
        [Parameter()][AllowEmptyString()][string]$InstanceName = "",
        [Parameter()][int]$Port = 1433,
        [Parameter()][switch]$IncludeSSLstreamInfo = $false,
        [Parameter()][switch]$StrictEncrypt=$false,
        [Parameter()][ValidateSet("Tls13","Tls12", "Tls11", "Tls","Ssl3","SystemDefault")][string]$TlsType = "Tls12",
        [Parameter()][switch]$Silent=$false
    )

    $return=@{}
    $return['Certificate']=$null
    $return['sslStreamInfo']=$null

    if ($TlsType.Length -gt 1) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::$TlsType
    }
    if ((Get-Item "HKLM:\SOFTWARE\Microsoft\.NETFramework\v4.0.30319").GetValue("SystemDefaultTlsVersions") -ne 1 -or 
        (Get-Item "HKLM:\SOFTWARE\Microsoft\.NETFramework\v4.0.30319").GetValue("SchUseStrongCrypto") -ne 1) {
        Write-Warning @"
.NET 4.x registry keys to support TLS1.2 or higher are missing!
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\Microsoft\.NETFramework\v4.0.30319" /v SystemDefaultTlsVersions /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\Microsoft\.NETFramework\v4.0.30319" /v SchUseStrongCrypto /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\WOW6432Node\Microsoft\.NETFramework\v4.0.30319" /v SystemDefaultTlsVersions /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\WOW6432Node\Microsoft\.NETFramework\v4.0.30319" /v SchUseStrongCrypto /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\Microsoft\.NETFramework\v2.0.50727" /v SystemDefaultTlsVersions /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\Microsoft\.NETFramework\v2.0.50727" /v SchUseStrongCrypto /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\WOW6432Node\Microsoft\.NETFramework\v2.0.50727" /v SystemDefaultTlsVersions /t REG_DWORD /d 1 /f
c:\windows\system32\reg.exe Add "HKLM\SOFTWARE\WOW6432Node\Microsoft\.NETFramework\v2.0.50727" /v SchUseStrongCrypto /t REG_DWORD /d 1 /f
Then restart powershell, no computer restart needed.
"@
    }

    class TdsTlsStream : System.IO.Stream {
        [System.IO.Stream]$InnerStream
        [int]$PayloadLength = 0

        TdsTlsStream([System.IO.Stream]$InnerStream) {
            $this.InnerStream = $InnerStream
        }

        [bool] get_CanRead() { return $this.InnerStream.CanRead }
        [bool] get_CanWrite() { return $this.InnerStream.CanWrite }
        [bool] get_CanSeek() { return $this.InnerStream.CanSeek }
        [Int64] get_Length() { return $this.InnerStream.Length }
        [Int64] get_Position() { return $this.InnerStream.Position }
        [void] set_Position([Int64]$Value) { $this.InnerStream.Position = $Value }
        [int] get_ReadTimeout() { return $this.InnerStream.ReadTimeout }
        [int] get_WriteTimeout() { return $this.InnerStream.WriteTimeout }
        [void] Flush() { $this.InnerStream.Flush() }
        [Int64] Seek([Int64]$Offset, [System.IO.SeekOrigin]$Origin) { return $this.InnerStream.Seek($Offset, $Origin) }
        [void] SetLength([Int64]$Value) { $this.InnerStream.SetLength($Value) }

        [int] Read([byte[]]$Buffer, [int]$Offset, [int]$Count) {
            # We need to strip off the TDS header before setting the Buffer
            if ($this.PayloadLength -eq 0) {
                $header = [byte[]]::new(8)
                $read = 0
                while ($read -lt 8) {
                    $read += $this.InnerStream.Read($header, 0, 8)
                }
                $lengthBeforeHeader = [System.BitConverter]::ToUInt16([byte[]]@($header[3], $header[2]), 0)
                $lengthBeforeHeader -= 8
                $this.PayloadLength = $lengthBeforeHeader
            }

            if ($Count -gt $this.PayloadLength) {
                $Count = $this.PayloadLength
            }
            $read = $this.InnerStream.Read($Buffer, $Offset, $Count)
            $this.PayloadLength -= $read
            return $read
        }

        [void] Write([byte[]]$Buffer, [int]$Offset, [int]$Count) {
            $newPayload = $this.GenerateTdsHeader($Buffer, $Offset, $Count)
            $this.InnerStream.Write($newPayload, 0, $newPayload.Length)
        }

        [byte[]] GenerateTdsHeader([byte[]]$Payload, [int]$Offset, [int]$Count) {
            # The length is big endian encoded so it is inserted in reverse order
            $lengthBytes = [System.BitConverter]::GetBytes([uint16]($Count + 8))
            $newPayload = [byte[]]::new(8 + $Count)
            $newPayload[0] = 0x12  # Type - Pre-Login
            $newPayload[1] = 0x01  # Status - End of message (EOM)
            $newPayload[2] = $lengthBytes[1]
            $newPayload[3] = $lengthBytes[0]
            $newPayload[4] = 0  # SPID
            $newPayload[5] = 0  # SPID
            $newPayload[6] = 0  # PacketID
            $newPayload[7] = 0  # Window
            [System.Array]::Copy($Payload, $Offset, $newPayload, 8, $Count)

            return $newPayload
        }
    }

    $udpClient = $socket = $targetStream = $sslStream = $null
    try {
        $pipeName = if ($InstanceName -and $InstanceName -ne 'MSSQLSERVER') {
            'MSSQL${0}\sql\query' -f $InstanceName
        } else {
            'sql\query'
        }

        if ($ConnectionType -eq "SQLBrowser") {
            # Use the SQLBrowser
            # https://learn.microsoft.com/en-us/openspecs/windows_protocols/mc-sqlr/2e1560c9-5097-4023-9f5e-72b9ff1ec3b1
            $udpClient = [System.Net.Sockets.UdpClient]::new($ComputerName, 1434)
            $udpClient.Client.SendTimeout = $ConnectTimeout
            $udpClient.Client.ReceiveTimeout = $ConnectTimeout
            $null = $udpClient.Send([byte[]]@(0x03), 1)  # CLNT_UCAST_EX
            $resp = $udpClient.Receive([ref]$null)

            $respSize = [System.BitConverter]::ToUInt16($resp, 1)
            $rawResponse = [System.Text.Encoding]::UTF8.GetString($resp, 3, $respSize)
            Write-Verbose -Message "Recieved SQL Browser response: '$rawResponse'"
            $response = $rawResponse -split ';'

            $instanceInfo = [Ordered]@{}
            $remoteInstance = @(
                for ($i = 0; $i -lt $response.Length; $i += 2) {
                    if ($response[$i]) {
                        $instanceInfo[$response[$i]] = $response[$i + 1]
                    } elseif ($i -eq $response.Length - 1) {
                        break
                    } else {
                        $info = [PSCustomObject]$instanceInfo
                        Write-Verbose -Message "Processed SQL Browser Response:`n$($info | Out-String)"
                        $info
                        $instanceInfo = [Ordered]@{}
                        $i -= 1
                    }
                }
            ).Where({ -not $InstanceName -or $_.InstanceName -eq $InstanceName})[0] # | Where-Object { -not $InstanceName -or $_.InstanceName -eq $InstanceName } | Select-Object -First 1

            if ($remoteInstance.np) {
                $ConnectionType = 'NamedPipe'
                $ComputerName = $remoteInstance.ServerName
                $pipeName = $remoteInstance.np -replace "\\\\.*?\\pipe\\(.*)", '$1'
            } elseif ($remoteInstance.tcp) {
                $ConnectionType = 'TCP'
                $ComputerName = $remoteInstance.ServerName
                $Port = $remoteInstance.tcp
            } else {
                throw "Failed to receive any SQL Browser responses from $($ComputerName):1434, cannot continue"
            }
        }

        if ($ConnectionType -eq "TCP") {
            Write-Verbose -Message "Connecting to TCP/IP endpoint $($ComputerName):$Port"
            $socket = [System.Net.Sockets.TcpClient]::new()
            $connectTask = $socket.ConnectAsync($ComputerName, $Port)
            if (-not $connectTask.Wait($ConnectTimeout)) {
                throw "Timed out connecting to TCP/IP endpoint $($ComputerName):$Port"
            }
            $null = $connectTask.GetAwaiter().GetResult()
            $targetStream = $socket.GetStream()
        } else {
            Write-Verbose -Message "Connecting to Named Pipe endpoint \\$($ComputerName)\pipe\$pipeName"
            $targetStream = [System.IO.Pipes.NamedPipeClientStream]::new($ComputerName,$pipeName,[System.IO.Pipes.PipeDirection]::InOut)
            $targetStream.Connect($ConnectTimeout)
        }

        # Before TDS 8.0, TLS was done after the Pre-Login message after it was
        # negotiated with the server. It also needs to prepend a header to each TLS
        # payload making it more difficult. TDS 8.0 (Encrypt=strict) is a lot
        # simpler as the TLS handshake is done before anything.
        if ($StrictEncrypt) {
            Write-Verbose -Message "Using TDS 8 TLS Handshake"
            $streamToWrap = $targetStream
        } else {
            Write-Verbose -Message "Using TDS 7.x Pre-Login method for the TLS handshake"

            # This is a pre-calculated TDS Pre-Login payload with the ENCRYPTION
            # value of ENCRYPT_REQ (0x03).
            # https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-tds/60f56408-0188-4cd5-8b90-25c6f2423868
            $tdsPreLogin = [byte[]]@(
                0x12, 0x01, 0x00, 0x2f, 0x00, 0x00, 0x01, 0x00,
                0x00, 0x00, 0x1a, 0x00, 0x06, 0x01, 0x00, 0x20,
                0x00, 0x01, 0x02, 0x00, 0x21, 0x00, 0x01, 0x03,
                0x00, 0x22, 0x00, 0x04, 0x04, 0x00, 0x26, 0x00,
                0x01, 0xff, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
            )
            $targetStream.Write($tdsPreLogin, 0, $tdsPreLogin.Count)

            $headerBytes = [byte[]]::new(8)
            $read = 0
            while ($read -ne $headerBytes.Length) {
                $read += $targetStream.Read($headerBytes, $read, $headerBytes.Length - $read)
            }

            # Integer values are big endian encoded so swap them around. It also
            # includes the header length which we've already gotten
            $payloadLength = [System.BitConverter]::ToUInt16([byte[]]@($headerBytes[3], $headerBytes[2]), 0)
            $payloadLength -= 8

            $tdsPreLoginResp = [byte[]]::new($payloadLength)
            $read = 0
            while ($read -ne $tdsPreLoginResp.Length) {
                $read += $targetStream.Read($tdsPreLoginResp, $read, $tdsPreLoginResp.Length - $read)
            }

            # The TDS Pre-Login payload starts with a variable amount of headers
            #	TYPE - BYTE
            #	OFFSET - USHORT (offset in the payload of the value)
            #	LENGTH - USHORT
            # The headers are terminated with the type 0xFF. We want to extract the
            # value for the ENCRYPT type (1) from the payload to see if the server
            # supported encryption.
            $serverEncrypt = 0
            $offset = 0
            while ($true) {
                $plOptionType = $tdsPreLoginResp[$offset]
                if ($plOptionType -eq 0xFF) {
                    break
                } elseif ($plOptionType -ne 1) {
                    $offset += 5
                    continue
                }

                $valueOffset = [System.BitConverter]::ToUInt16([byte[]]@($tdsPreLoginResp[$offset + 2], $tdsPreLoginResp[$offset + 1]), 0)
                $serverEncrypt = $tdsPreLoginResp[$valueOffset]
                break
            }

            # Strip off the extra flags, we only care about these specific bits
            $serverEncrypt = $serverEncrypt -band 0x0F

            # ENCRYPT_OFF, ENCRYPT_NOT_SUP
            if ($serverEncrypt -in @(0, 2)) {
                $msg = 'Server reported an encryption level of 0x{0:X2} which indicates it does not support TDS encryption.' -f $serverEncrypt
                throw $msg
            }

            # Now we know the server supports TLS we need to wrap the raw stream
            # with a custom wrapper to ensure each TLS payload sent below is
            # preceeded with the TDS header as required. While not implemented
            # there is a note that TDS 7.1 or earlier (SQL Server 2000 or earlier)
            # should use the table response type (0x04) instead. As this is so old
            # I'm not going to implement that.
            $streamToWrap = [TdsTlsStream]::new($targetStream)
        }

        # Create the SslStream with a disable certificate verification callback.
        # This allows it to connect to a self signed or cert with different
        # hostname. The callback will also capture more information about the peer
        # Allows us to emit warnings if it was going to fail.
        $certState = @{}
        $sslStream = [System.Net.Security.SslStream]::new($streamToWrap, $false, {
                param($Sender, $Certificate, $Chain, $SslPolicyErrors)
                $certState.Chain = $chain
                $certState.SslPolicyErrors = $SslPolicyErrors
                $true
            })

        Write-Verbose -Message "Starting TLS Handshake"
        if ($StrictEncrypt) {
            $sslStream.ReadTimeout = $ConnectTimeout
            $sslStream.WriteTimeout = $ConnectTimeout
        }
        $sslStream.AuthenticateAsClient($ComputerName)
        Write-Verbose -Message "TLS result: $($certState.SslPolicyErrors)"
        # I, Joachim, want that info to be avail as well.
        $return['sslStreamInfo'] = $sslStream | Select-Object *
        # Example of what we would want.
        # TransportContext          : System.Net.SslStreamContext
        # IsAuthenticated           : True
        # IsMutuallyAuthenticated   : False
        # IsEncrypted               : True
        # IsSigned                  : True
        # IsServer                  : False
        # SslProtocol               : Tls12
        # CheckCertRevocationStatus : False
        # LocalCertificate          : 
        # RemoteCertificate         : System.Security.Cryptography.X509Certificates.X509Certificate
        # CipherAlgorithm           : Aes256
        # CipherStrength            : 256
        # HashAlgorithm             : Sha384
        # HashStrength              : 0
        # KeyExchangeAlgorithm      : 44550
        # KeyExchangeStrength       : 384
        # CanSeek                   : False
        # CanRead                   : True
        # CanTimeout                : False
        # CanWrite                  : True
        # ReadTimeout               : -1
        # WriteTimeout              : -1
        # Length                    : 0
        # Position                  : 0
        # LeaveInnerStreamOpen      : False

        if ($certState.SslPolicyErrors -ne 'None') {
            $msg = @(
                "Client does not trust remote certificate: $($certState.SslPolicyErrors)"
                $certState.ChainStatus | ForEach-Object { $_.Status; $_.StatusInformation }
            ) -join ([System.Environment]::NewLine)
            Write-Warning -Message $msg.TrimEnd()
        }

        $Cert = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($sslStream.RemoteCertificate)
        $return['Certificate'] = $Cert
        Write-Verbose -Message "Found cert for $($cert.Subject), UsageList: $($cert.EnhancedKeyUsageList -join ", "), SANs: $($cert.DnsNameList -join ", ") $($cert | Select-Object * | Out-String -Width 9999)"
        if ($IncludeSSLstreamInfo) {
            $return
        } else {
            $Cert
        }
    } catch {
        if ($Silent -ne $true) {
            $PSCmdlet.WriteError($_)
            Write-Verbose "If the error is 'AuthenticateAsClient' with 'the client and server cannot communicate, because they do not possess a common algorithm'`nnmap --script ssl-enum-ciphers -p $Port $ComputerName`ncompare with: SOFTWARE\Policies\Microsoft\Cryptography\Configuration\SSL\00010002`nI had an unfixable case where the local installation was f-ed up, every other machine had no problem." -Verbose
        }
    } finally {
        if ($udpClient) { $udpClient.Dispose() }
        if ($sslStream) { $sslStream.Dispose() }
        if ($targetStream) { $targetStream.Dispose() }
        if ($socket) { $socket.Dispose() }
    }
}
