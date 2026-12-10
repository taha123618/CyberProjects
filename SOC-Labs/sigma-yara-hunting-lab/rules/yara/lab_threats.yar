rule Lab_Suspicious_Webshell_Marker
{
    meta:
        description = "Detects benign synthetic PHP/JSP webshell patterns for SOC YARA training"
        author = "SOC-Labs Engineering"
        mitre_attack = "T1505.003"
        severity = "high"
    strings:
        $php_tag = "<?php" ascii nocase
        $eval_call = /eval\s*\(\s*\$_(GET|POST|REQUEST)/ ascii nocase
        $lab_marker = "SOC_LAB_SYNTHETIC_WEBSHELL_FIXTURE" ascii
    condition:
        ($php_tag and $eval_call) or $lab_marker
}

rule Lab_Suspicious_Credential_Harvester_Strings
{
    meta:
        description = "Detects benign synthetic credential-access test indicators"
        author = "SOC-Labs Engineering"
        mitre_attack = "T1003"
        severity = "high"
    strings:
        $s1 = "sekurlsa::logonpasswords" ascii wide nocase
        $s2 = "/etc/shadow" ascii
        $s3 = "SOC_LAB_CRED_DUMP_FIXTURE" ascii
    condition:
        $s3 or ($s1 and $s2)
}
