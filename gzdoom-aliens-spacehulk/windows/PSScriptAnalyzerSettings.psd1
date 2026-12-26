@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # These scripts talk to the person running them.
        'PSAvoidUsingWriteHost'
        # Names such as the game path are the words a person uses.
        'PSUseSingularNouns'
    )
}
