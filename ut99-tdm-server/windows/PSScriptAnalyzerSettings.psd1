@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # These scripts talk to the person running them.
        'PSAvoidUsingWriteHost'
        # New-UTPassword only returns a string. It does not change the machine.
        'PSUseShouldProcessForStateChangingFunctions'
        # OldUnreal publishes an MD5 for the disc image as well as a SHA-256.
        # The download is rejected unless both match.
        'PSAvoidUsingBrokenHashAlgorithms'
        # Names such as passwords, maps, and disc contents are the words a person uses.
        'PSUseSingularNouns'
    )
}
