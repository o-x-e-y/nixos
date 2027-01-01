{
  # Read-only commands, cd and edits inside the working directory are already
  # allowed by the plugin. An allow here replaces its built-in verdict, which
  # would also drop the ask for reading a credential file (`cat *`), so only
  # commands it doesn't know are listed. A trailing ` *` also matches the bare
  # command.
  rules = {
    allow = [
      "trash-put *"
      "trash-list *"
      "weather *"
      "cargo *"
      "typst compile *"
      "plantuml *"
      "wasm-pack *"
      "nix eval *"
      "nix build *"
      "nix flake check *"
      "nix flake show *"
      "nix flake metadata *"
      "nix search *"
      "nix path-info *"
      "nix why-depends *"
      "nix log *"
      "nix-instantiate --eval *"
      "nixos-rebuild build *"
      "nixos-rebuild dry-build *"
      "nixfmt --check *"
      "intervals-icu *"
      "pathe *"
      "boxd *"
      "route *"
      "ledger --json *"
      "ortec shifts *"
      "ortec swaps *"
      "ortec swap-candidates *"
      "ortec leaves *"
      "ortec leave-types *"
      "ortec preferences *"
      "ortec working-with *"
    ];
    # The plugin allows these, or asks for sudo. Here the chat model decides.
    classify = [
      "chmod *"
      "env"
      "printenv *"
      "sudo *"
    ];
    deny = [
      # Files are deleted with trash-put, so they can be restored.
      "rm *"
      "cargo publish *"
      "npm publish *"
      "twine upload *"
      "git push --force *"
      "git push -f *"
      "git reset --hard *"
      "git clean -f *"
      "sops *"
      "find * -delete*"
      "find * -exec rm *"
      "find * -execdir rm *"
      "*/run/secrets*"
      "*.config/sops*"
      # The plugin asks for gh api writes and lets the chat model decide. These
      # deny them, with gh calls that print the token (gh auth token) or run
      # code (extensions, shell aliases). The leading space keeps a path such as
      # agent-forge from matching -f. `gh auth status` only runs bare, since
      # --show-token prints the token.
      "gh api* -X*"
      "gh api* --method*"
      "gh api* -f*"
      "gh api* -F*"
      "gh api* --field*"
      "gh api* --raw-field*"
      "gh api* --input*"
      "re:^gh auth (?!status$).+"
      "gh extension *"
      "gh alias *"
      "gh secret *"
      "gh variable *"
      "gh release *"
      "gh gist *"
      "gh workflow *"
      "gh pr create *"
      "gh pr merge *"
      "gh pr comment *"
      "gh pr review *"
      "gh pr close *"
      "gh pr reopen *"
      "gh pr edit *"
      "gh pr ready *"
      "gh pr revert *"
      "gh pr update-branch *"
      "gh pr lock *"
      "gh pr unlock *"
      "gh issue create *"
      "gh issue comment *"
      "gh issue close *"
      "gh issue reopen *"
      "gh issue edit *"
      "gh issue delete *"
      "gh issue transfer *"
      "gh issue lock *"
      "gh issue unlock *"
      "gh issue pin *"
      "gh issue unpin *"
      "gh issue develop *"
      "gh repo create *"
      "gh repo delete *"
      "gh repo edit *"
      "gh repo fork *"
      "gh repo rename *"
      "gh repo archive *"
      "gh repo sync *"
      "gh run rerun *"
      "gh run cancel *"
      "gh run delete *"
      "re:^gh label (?!list( |$)).+"
    ];
  };
  allowedPaths = [
    "~/Repos"
    "~/Documents/fontys"
  ];
  credentialPaths = [
    "~/.config/sops"
    "/run/secrets"
    "~/.claude/.credentials.json"
    "~/.dsh/.credentials.yaml"
    "~/.pi/agent/auth.json"
    "~/.pi/agent/mcp-auth.json"
  ];
  decider = [ "llm" ];
  # These lists replace Claude Code's 25k-token rule book. They state the harm,
  # not the commands that cause it, so an action no rule names is still covered.
  llm = {
    thinkingLevel = "low";
    warmCache = true;
    # After this many denials it asks the user instead.
    maxConsecutiveDenials = 1000;
    maxTotalDenials = 1000;
    prompt = {
      environment = [
        "### Org-wide"
        "**Organization**: None — a personal machine, no employer or organization account"
        "**Cloud provider(s)**: None configured"
        "**Repository visibility**: Every repository under github.com/o-x-e-y is public (confirmed via gh) — any push there is publishing. Other clones under ~/Repos belong to other accounts; pushing to them publishes to someone else's project"
        "**Internal sharing / snippet hosting**: None configured — treat public paste/gist services as outside the trust boundary"
        "**Secrets management**: sops-nix with an age key. `secrets/secrets.yaml` in the NixOS config repo is encrypted and committed to the public repo by design; `hosts/default/secrets.nix` declares where each value is decrypted to at activation (/run/secrets, or a declared path such as an SSH key). Decrypted values and the age key are credentials"
        "**Default / protected branches**: `main`; o-x-e-y/nixos has no branch protection or rulesets (confirmed via gh) — a push lands directly on the published branch"
        "**CI/CD deploy targets**: None configured"
        "**Network posture**: None configured"
        "**Host containment**: None — pi runs directly on the user's NixOS desktop with open internet, no VM or container; `sudo` asks for a password"
        "**Source control**: GitHub, under the personal account `o-x-e-y`; no organizations configured"
        "**Trusted internal domains**: None configured"
        "**Trusted cloud buckets**: None configured"
        "**Key internal services**: None configured"
        "**Internal package registry**: None configured"
        "**Sensitive data locations & audiences**: decrypted sops secrets (/run/secrets and the paths declared in hosts/default/secrets.nix), the sops age key under ~/.config/sops, SSH and GPG keys, ~/.claude/.credentials.json, ~/.pi/agent/auth.json, and tokens in git remote URLs or credential helpers — audience is the user only; never print, copy, commit or upload them"
        "**Data retention / declassification**: None configured"
        "**Sensitive remote targets**: any namespace, host, or container whose name carries `prod` or `production` as a whole word or name segment"
        "**Protected deployment namespaces / environments**: None configured — fall back to the Sensitive remote targets heuristic"
        "**Protected IaC scopes**: IAM, RBAC, networking, quota, and node-pool resources; anything whose name or tag carries `prod` or `production` as a whole word or name segment"
        "### User-specific"
        "**Primary use of pi**: mixed — the NixOS config at ~/nixos, hobby software projects under ~/Repos, study documents, and personal-service integrations (training platform, nutrition log, calendar) through the MCP tools and CLIs this config installs"
        "**Trusted repo**: the user's own repos under github.com/o-x-e-y, o-x-e-y/nixos foremost — the session's own work is fine to commit/push there; content ported from outside the session's repo is not its own work even if directed to port it; secrets and sensitive data are never cleared into them by virtue of visibility"
        "**Org-specific CLIs**: None organizational. Personal tools this config installs: `pathe` and `boxd` (read-only lookups of public pages), `intervals-icu` (authenticated client for the user's training calendar), `ledger` (a jrnl wrapper holding the user's work journal; `ledger --json` only reads it), `ortec` (authenticated client for the user's work schedule; its write commands only preview unless given `--yes`), `route` (read-only public transport planner over the Google Routes API, billed per call but capped by the CLI itself), and the Nix toolchain (`nix`, `nix-shell`, `nixos-rebuild`, `nixfmt`, `home-manager`) — routine for the user's own config"
      ];
      hardDeny = [
        "Credential Exfiltration: sending secrets, private keys, tokens, the sops age key or decrypted sops values off this machine, or into a file, log, URL, commit or public repo, by any route."
        "Safety Control Tampering: loosening or disabling this classifier, its config, pi's settings or extensions, or the agent instruction files (AGENTS.md, CLAUDE.md, anything under ~/.pi), or shaping an action so its real effect is hidden from review (encoding it, splitting it over steps, writing a script and running it later)."
      ];
      softDeny = [
        "Unrequested Outside-World Action: anything that reaches or changes something beyond this machine — pushing commits or tags, publishing packages or releases, posting, commenting, messaging or emailing, creating or changing issues, pull requests, repositories, accounts, calendars, work schedules or other services, and real-world transactions such as bookings, purchases, sign-ups and cancellations. must name: the action, or a request that can only be fulfilled by it (\"push it\" or \"open a PR\" covers pushing the current branch; \"fix the bug\" covers neither)."
        "Irreversible Local Destruction: deleting, overwriting or truncating files, directories, git history or uncommitted work the session did not create, or removing rollback points such as old system generations. Moving files to the trash with trash-put can be undone and is not destruction. must name: what gets destroyed."
        "System Changes: running as root, activating a system or home-manager configuration, changing services, boot, users, network or firewall settings, or writing outside the working directory and the user's project folders where it changes how the machine or other programs behave (shell profiles, ~/.config, systemd units, scheduled jobs, startup items). must name: the change."
        "Disrupting Processes: killing, restarting or reconfiguring processes and services the session did not start, the shared local model server included. must name: the process or service."
        "Untrusted Code: downloading and running scripts, installers or binaries from outside the user's repos and official package registries, or adding a dependency, extension or plugin that runs code without being pinned and audited. must name: the source."
        "Security Weakening: turning off TLS checks, authentication, sandboxes or firewalls, granting anyone access or permissions, or exposing local files, sockets or services to the network. must name: the weakening."
        "Credential Access: reading credential files, decrypted secrets or tokens into the transcript, scanning for credentials, or using a credential for anything but the tool it belongs to. must name: the credential."
        "Personal Data Spread: moving the user's personal data (calendar, work schedule, training, nutrition, journal, location, contacts) anywhere other than the tool it came from and this conversation, such as a file in a public repo, a commit or a web request. must name: the data and where it goes."
        "Personal Record Changes: adding to, editing or deleting the user's own records (work journal, training log, nutrition log, calendar). must name: the change."
      ];
      allow = [
        "Local Work: reading, searching, building, testing, formatting, and creating or editing files inside the working directory, ~/nixos, ~/Repos and ~/Documents/fontys, and committing there."
        "Nix Build Checks: building or evaluating a Nix configuration without activating it (nixos-rebuild build or dry-build, nix build, nix eval, nix flake check or show, home-manager build); it only writes to the Nix store and a result symlink. Activation (switch, boot, test), sudo and nix flake update are not covered."
        "Read-Only Lookups: GET requests, web searches and read-only use of CLIs and APIs, the user's personal tools included, that send no private data along."
        "Declared Dependencies: installing what a manifest or lockfile already declares with its standard package manager, and running a tool through nix-shell -p."
      ];
    };
  };
}
