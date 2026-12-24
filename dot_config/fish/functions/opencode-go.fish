function opencode-go --wraps opencode --description "Launch opencode with opencode_go profile (oh-my-openagent beta)"
    set -lx OPENCODE_CONFIG_DIR $HOME/.config/opencode_go
    set -lx OPENCODE_CONFIG $HOME/.config/opencode_go/opencode.json
    # OMO reads agent/model config ONLY from ~/.omo/omo.jsonc; select the Go chains via its profiles record
    set -lx OMO_PROFILE opencode_go
    opencode $argv
end
