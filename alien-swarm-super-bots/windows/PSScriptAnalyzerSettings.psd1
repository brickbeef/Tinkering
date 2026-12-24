@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # These scripts talk to the person running them.
        'PSAvoidUsingWriteHost'
        # Names such as the Steam library path are the words a person uses.
        'PSUseSingularNouns'
        # Install and uninstall change files on disk. The scripts already confirm by running.
        'PSUseShouldProcessForStateChangingFunctions'
    )
}
