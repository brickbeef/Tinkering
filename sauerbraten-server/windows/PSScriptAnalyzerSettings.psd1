@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # These scripts talk to the person running them.
        'PSAvoidUsingWriteHost'
        # New-SauerPassword only returns a string. It does not change the machine.
        'PSUseShouldProcessForStateChangingFunctions'
        # Names such as passwords and maps are the words a person uses.
        'PSUseSingularNouns'
    )
}
