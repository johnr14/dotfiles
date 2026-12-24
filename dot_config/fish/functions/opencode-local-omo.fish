function opencode-local-omo --wraps opencode --description "Launch opencode with the local Inkling role-split profile (dynamic model sync)"
    set -l config_dir $HOME/.config/opencode_local_omo
    set -l config $config_dir/opencode.json
    set -l sync_script $HOME/.local/bin/opencode-local-omo-sync

    mkdir -p $config_dir

    # Probe local endpoints (192.168.1.132:8080/8081) and regenerate the V2 config.
    # Never touches ~/.omo/omo.jsonc or opencode-go settings.
    if test -x $sync_script
        set -lx OPENCODE_LOCAL_OMO_CONFIG $config
        $sync_script
        if test $status -ne 0
            echo "opencode-local-omo: WARNING - model sync failed, using existing config as-is" >&2
        end
    else
        echo "opencode-local-omo: WARNING - missing $sync_script, using existing config as-is" >&2
    end

    set -lx OPENCODE_CONFIG_DIR $config_dir
    set -lx OPENCODE_CONFIG $config
    # Private server: do not attach to the shared opencode-go background service.
    opencode --standalone $argv
end
