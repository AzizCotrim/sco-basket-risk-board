/// Client TLS configuration for the live Open-Meteo path (02-RESEARCH Pitfall 5).
///
/// A dedicated config is created on purpose: the config shipped in the image (the feature tracker's)
/// does not verify the peer, and "DefaultSSL" is not activated. This one verifies the peer against the
/// system CA bundle. Peer verification is never turned off here.
Class BasketRisk.Setup.SSL Extends %RegisteredObject
{

/// System CA bundle of the SCO image (Debian based).
Parameter CAFILE = "/etc/ssl/certs/ca-certificates.crt";

/// Creates the client TLS config when it does not exist. Idempotent. An existing config of that name
/// that does not verify the peer is an error: it is never reused and never silently rewritten.
ClassMethod Ensure(name As %String = "BasketRisk.OpenMeteo") As %Status
{
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if ##class(Security.SSLConfigs).Exists(name) {
            set sc=##class(Security.SSLConfigs).Get(name,.have)
            if $$$ISERR(sc) return sc
            if $get(have("VerifyPeer"))'=1 return $$$ERROR($$$GeneralError,"TLS config "_name_" exists but does not verify the peer")
            return $$$OK
        }
        set props("Description")="BasketRisk Open-Meteo client"
        set props("Type")=0
        set props("VerifyPeer")=1
        set props("CAFile")=..#CAFILE
        set props("Enabled")=1
        set sc=##class(Security.SSLConfigs).Create(name,.props)
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

}
