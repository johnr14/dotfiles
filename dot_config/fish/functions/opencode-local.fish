function opencode-local --wraps opencode --description "Launch opencode with local vllm profile, auto-detecting available model"
    set -l config_dir $HOME/.config/opencode_local
    set -l config $config_dir/opencode.json

    # Fetch available model from vLLM
    set -l vllm_model (curl -s --max-time 3 http://192.168.1.132:8111/v1/models | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data'][0]['id'])" 2>/dev/null)

    if test -z $vllm_model
        echo "opencode-local: WARNING - cannot reach vLLM at 192.168.1.132:8111, using config as-is"
    else
        # Ensure config dir exists
        mkdir -p $config_dir

        # Update (or create) config with current vLLM model
        python3 -c "
import json, os, sys

config_path = '$config'
vllm_model = '$vllm_model'
base_url = 'http://192.168.1.132:8111/v1'

try:
    if os.path.exists(config_path):
        with open(config_path, 'r') as f:
            cfg = json.load(f)
    else:
        cfg = {}

    # Set model
    cfg['model'] = f'vllm/{vllm_model}'

    # Ensure provider section
    cfg.setdefault('provider', {})
    cfg['provider'].setdefault('vllm', {})
    vllm_cfg = cfg['provider']['vllm']

    # Set provider options
    vllm_cfg.setdefault('npm', '@ai-sdk/openai-compatible')
    vllm_cfg.setdefault('name', 'vllm (local)')
    vllm_cfg.setdefault('options', {})
    vllm_cfg['options']['baseURL'] = base_url
    vllm_cfg['options']['apiKey'] = 'sk-local'

    # Register model under provider
    vllm_cfg.setdefault('models', {})
    if vllm_model not in vllm_cfg['models']:
        vllm_cfg['models'][vllm_model] = {
            'name': vllm_model.split('/')[-1] + ' local',
            'limit': {
                'context': 190000,
                'output': 32000
            }
        }

    # Ensure enabled_providers includes vllm
    cfg.setdefault('enabled_providers', [])
    if 'vllm' not in cfg['enabled_providers']:
        cfg['enabled_providers'].append('vllm')

    # Ensure schema
    cfg.setdefault('\$schema', 'https://opencode.ai/config.json')

    with open(config_path, 'w') as f:
        json.dump(cfg, f, indent=2)
        f.write('\n')

except Exception as e:
    print(f'opencode-local: config update failed: {e}', file=sys.stderr)
" 2>&1 | while read -l line; echo "$line"; end

        # Update (or create) oh-my-opencode-slim plugin config with current vLLM model
        set -l omo_config $config_dir/oh-my-opencode-slim.json
        python3 -c "
import json, os, sys

config_path = '$omo_config'
model_ref = 'vllm/$vllm_model'

TEMPLATE = {
    'orchestrator': {'variant': 'high', 'skills': ['*'], 'mcps': ['*', '!context7']},
    'oracle': {'variant': 'high', 'skills': ['simplify'], 'mcps': []},
    'librarian': {'variant': 'low', 'skills': [], 'mcps': ['context7', 'gh_grep']},
    'explorer': {'variant': 'low', 'skills': [], 'mcps': []},
    'designer': {'variant': 'medium', 'skills': [], 'mcps': []},
    'fixer': {'variant': 'high', 'skills': [], 'mcps': []},
}

try:
    is_new = not os.path.exists(config_path)
    if is_new:
        cfg = {'\$schema': 'https://unpkg.com/oh-my-opencode-slim@latest/oh-my-opencode-slim.schema.json', 'preset': 'local'}
    else:
        with open(config_path, 'r') as f:
            cfg = json.load(f)

    if is_new:
        agents = cfg.setdefault('presets', {}).setdefault('local', {})
        for name, tpl in TEMPLATE.items():
            entry = dict(tpl)
            entry['model'] = model_ref
            agents[name] = entry
    else:
        presets = cfg.get('presets', {})
        if isinstance(presets, dict):
            for agents in presets.values():
                if isinstance(agents, dict):
                    for entry in agents.values():
                        if isinstance(entry, dict):
                            entry['model'] = model_ref
        for entry in cfg.get('agents', {}).values():
            if isinstance(entry, dict):
                entry['model'] = model_ref

    with open(config_path, 'w') as f:
        json.dump(cfg, f, indent=2)
        f.write('\n')
    print('opencode-local: oh-my-opencode-slim.json set to ' + model_ref)

except Exception as e:
    print('opencode-local: oh-my-opencode-slim.json update failed: ' + str(e), file=sys.stderr)
" 2>&1 | while read -l line; echo "$line"; end
    end

    set -lx OPENCODE_CONFIG_DIR $config_dir
    set -lx OPENCODE_CONFIG $config
    opencode $argv
end
