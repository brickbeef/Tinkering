@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # These scripts talk to the person running them.
        'PSAvoidUsingWriteHost'
        # New-T2Password only returns a string. It does not change the machine.
        'PSUseShouldProcessForStateChangingFunctions'
        # The freeware installer has a published MD5 as well as the SHA-256
        # computed for this setup. The download is rejected unless both match.
        'PSAvoidUsingBrokenHashAlgorithms'
        # Names such as passwords and maps are the words a person uses.
        'PSUseSingularNouns'
    )
}
