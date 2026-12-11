---
title: "Moshi: phone access to the t490s"
type: reference
status: active
created: 2026-12-10
updated: 2026-12-11
tags: [moshi, nixos, home-manager, ssh, mosh, opencode]
---

# Moshi: phone access to the t490s

[Moshi](https://getmoshi.app/) is a phone terminal that connects straight to
your own machine over SSH or mosh — no session relay. With `moshi-hook` it also
turns coding-agent events into an inbox with approvals, and renders OpenCode
sessions in a native chat view. This setup targets the NixOS `t490s` over the
LAN; Tailscale is a deliberate follow-up.

## What is managed

| Path | Role |
| --- | --- |
| `pkgs/moshi-hook.nix` | Pinned upstream tarball (v0.4.78), sha256 from Moshi's `checksums.txt`. |
| `pkgs/moshi-opencode-plugin.nix` | Runs that pinned binary's `install --target opencode` at build time so the plugin is immutable in the Nix store. |
| `modules/nixos/ssh-moshi.nix` | OpenSSH with key-only auth, firewall for 22/tcp and mosh's 60000–61000/udp. |
| `home/moshi.nix` | `mosh` and the `moshi-hook` CLI, the `moshi-hook serve` systemd user unit, and symlinks to the generated plugin. |
| `workstation/hosts/t490s/configuration.nix` | Imports the NixOS module. |
| `home/default.nix` | Imports the home module (Linux-gated). |

`~/.ssh/authorized_keys` stays user-owned so Moshi's Easy Pair can add the
phone's key. Pairing state and logs stay Moshi-owned under `~/.config/moshi/`
and `~/.local/state/moshi/`, outside the Nix store — a rebuild never re-pairs
or overwrites them.

The OpenCode plugin is generated at build time by the pinned `moshi-hook
install --target opencode` and symlinked into `~/.config/opencode/plugins/` by
home-manager. It therefore always matches the daemon version and is
regenerated when the pin changes, without vendoring the generated file or
writing to the home directory imperatively at activation. The plugin's debug
helper points at the same store path as the daemon.

The firewall rules are interface-agnostic: 22/tcp and 60000–61000/udp are
accepted on every network the t490s joins, a tailnet included. No router port
forwarding is configured here, but "LAN-only" would be inaccurate: any device
that can reach the host on such a network is allowed through the host firewall.

## First-time setup

1. Install Moshi on the phone and keep the t490s awake on AC power (the GNOME
   keep-awake setting is currently manual, not in this repo).
2. Apply the config, then start a new shell so `moshi-hook` from the profile is
   on `PATH`:

   ```sh
   just check
   just rebuild          # sshd + firewall
   just home             # daemon, mosh, OpenCode plugin, CLI
   ```

3. In Moshi, open Settings → Setup Guide and copy the pairing token. Pair
   without leaking the token to shell history:

   ```sh
   (
     read -rs 'token?Moshi pairing token: ' || exit
     printf '\n'
     MOSHI_PAIRING_TOKEN="$token" moshi-hook pair --store file
   )
   ```

4. Add the phone key to the t490s: either Easy Pair
   (`moshi-hook host setup` — sshd is now running) or paste the phone's public
   key into `~/.ssh/authorized_keys`.
5. Verify, then add the host in Moshi by its LAN address/hostname and connect
   from the same Wi-Fi. Check the tmux session picker and, from a terminal
   session, the diff viewer:

   ```sh
   systemctl --user status moshi-hook
   moshi-hook doctor
   ```

Consider `moshi-hook e2ee enable`. Without it, notification summaries (short
prompt/response excerpts, approval commands) pass through Moshi's servers. With
it, the prompt/response text, approval commands and choices, your decisions,
and most metadata (project and pane names, model, tool, account, context
remaining) are sealed before they reach Moshi. Still readable by the server
for routing and delivery: event and session IDs, which agent, event type,
timestamps, usage percentages, pairing details and the host's IP. See
[Moshi's privacy notes](https://getmoshi.app/docs/hooks#data-privacy) and
[E2EE details](https://getmoshi.app/docs/e2ee).

## Upgrades and self-update

The daemon runs from a read-only Nix store path. Moshi's built-in self-update
(checks every ~6 hours by default, per the
[upstream docs](https://getmoshi.app/docs/hooks#update)) tries to write a temp
file next to the executable and fails with `open .../.moshi-hook-update-*:
permission denied`. That is expected and harmless: the running binary stays at
the pinned version. `moshi-hook update` is not the upgrade path on this host.

To upgrade, change `version` and both hashes in `pkgs/moshi-hook.nix`, then run
`just check` and `just home`. The OpenCode plugin derivation regenerates from
the new binary automatically. Verify with `moshi-hook version` and
`moshi-hook doctor` (the latter checks the daemon and gateway versions).

If repeated update checks are noisy, `moshi-hook set auto-update off` disables
them in Moshi-owned state under `~/.config/moshi/` without unpairing.

## Tailscale later

The t490s already runs Tailscale (`modules/nixos/tailscale.nix`), and the
planned firewall rules are interface-agnostic, so no Nix change is needed to
reach it away from home:

1. On the phone, either add Tailscale inside Moshi (Settings → Networks, Moshi
   4.8+) and set the host's **Reach Via** to that network, or install the
   Tailscale app and leave **Reach Via** on Direct.
2. In Moshi, use the t490s's Tailscale `100.x` address or MagicDNS name — not
   its LAN IP. Verify with `tailscale ping t490s`.
3. Keep **Tailscale SSH off** on the host: `sudo tailscale set --ssh=false`.
   Tailscale SSH hijacks port 22 before OpenSSH sees it, so Moshi's
   key-based pairing would hang and fail. Details in
   [Moshi's Tailscale docs](https://getmoshi.app/docs/tailscale#tailscale-ssh-is-not-ssh-over-tailscale).

Tailscale does not wake a sleeping machine; the t490s still has to be on.

## Work MacBook follow-up

The same module is shaped to extend to `eric-macbook`: the package already
includes an `aarch64-darwin` tarball; that host would need a launchd agent,
Remote Login enabled through nix-darwin, and pairing. A closed-lid Mac sleeps
even with mosh's UDP traffic, so keep it awake (lid open or
`caffeinate`/Amphetamine). See the upstream
[Herdr/Moshi notes](https://getmoshi.app/docs/tailscale#mac-sleep-with-tailscale).

## Sources

- [Moshi — install moshi-hook](https://getmoshi.app/docs/install-moshi-hook) and [agent hooks](https://getmoshi.app/docs/hooks) — official docs from Joel (@odd_joel).
- [alexjmiller5/nix-config](https://github.com/alexjmiller5/nix-config) (Alex Miller) — Homebrew tap/formula, brew launchd service, Easy Pair manual step and hidden-token pairing pattern.
- [nSimonFR/nic-os PR #651](https://github.com/nSimonFR/nic-os/pull/651) (nSimonFR-ai) — Nix-declared launchd agent, explicit service PATH, vendored hooks and sshd activation.
