@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # These scripts talk to the person running them.
        'PSAvoidUsingWriteHost'
        # Backup and restore change files. The names describe that.
        'PSUseShouldProcessForStateChangingFunctions'
        # Names such as bots and presets are the words a person uses.
        'PSUseSingularNouns'
    )
}
