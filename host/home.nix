{ pkgs, lib, inputs, system, ... }:
let username = "andrea";
    isDarwin = pkgs.stdenv.hostPlatform.isDarwin; in
{
  home.username = username;
  nix.package = pkgs.nix;
  nixpkgs.config.allowUnfree = true;
  home.homeDirectory = if isDarwin then /Users/${username} else /home/${username};
  home.stateVersion = "26.05";
  programs.home-manager.enable = true;
  services.ssh-agent.enable = !isDarwin;
  targets.genericLinux.enable = !isDarwin;
  # On NixOS the font comes from the system config; here HM links it into ~/Library/Fonts
  home.packages = lib.optionals isDarwin [
    inputs.iwi-dejavu.packages.${system}.default
    pkgs.alt-tab-macos
  ];
  targets.darwin.defaults = lib.mkIf isDarwin {
    # Ctrl+Cmd+drag anywhere in a window to move it
    NSGlobalDomain.NSWindowShouldDragOnGesture = true;
    # U.S. Accents keyboard (U.S. kept as fallback, plus emoji picker); applies after logout
    "com.apple.HIToolbox" = let
      layout = id: name: { InputSourceKind = "Keyboard Layout"; "KeyboardLayout ID" = id; "KeyboardLayout Name" = name; };
      accents = layout (-24601) "U.S. Accents"; in {
      AppleEnabledInputSources = [ accents (layout 0 "U.S.") { "Bundle ID" = "com.apple.CharacterPaletteIM"; InputSourceKind = "Non Keyboard Input Method"; } ];
      AppleSelectedInputSources = [ accents ];
    };
    "com.apple.Terminal" = {
      "Default Window Settings" = "Clear Dark";
      "Startup Window Settings" = "Clear Dark";
    };
  };
  # Copied, not symlinked: macOS doesn't reliably load symlinked layouts
  home.activation.usAccentsLayout = lib.mkIf isDarwin (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/Library/Keyboard Layouts"
    run cp -f ${pkgs.writeText "US-Accents.keylayout" (import ./us-accents.nix lib)} "$HOME/Library/Keyboard Layouts/US-Accents.keylayout"
    run chmod 644 "$HOME/Library/Keyboard Layouts/US-Accents.keylayout"
  '');
  # Caps Lock -> Control on the built-in keyboard (vendor-product 0-0), like System Settings > Modifier Keys
  targets.darwin.currentHostDefaults = lib.mkIf isDarwin {
    NSGlobalDomain."com.apple.keyboard.modifiermapping.0-0-0" = [
      { HIDKeyboardModifierMappingSrc = 30064771129; HIDKeyboardModifierMappingDst = 30064771296; }
    ];
  };
  # Terminal "Clear Dark": IwiDejaVu 13 (archived NSFont), close when shell exits cleanly
  home.activation.terminalProfile = lib.mkIf isDarwin (lib.hm.dag.entryAfter [ "setDarwinDefaults" ] ''
    p=$(mktemp); /usr/bin/defaults export com.apple.Terminal "$p"; cp "$p" "$p.old"
    if /usr/bin/plutil -extract "Window Settings.Clear Dark" xml1 -o /dev/null "$p" 2>/dev/null; then
      /usr/bin/plutil -replace "Window Settings.Clear Dark.shellExitAction" -integer 1 "$p"
      /usr/bin/plutil -replace "Window Settings.Clear Dark.Font" -data "YnBsaXN0MDDUAQIDBAUGBwpYJHZlcnNpb25ZJGFyY2hpdmVyVCR0b3BYJG9iamVjdHMSAAGGoF8QD05TS2V5ZWRBcmNoaXZlctEICVRyb290gAGkCwwVFlUkbnVsbNQNDg8QERITFFZOU1NpemVYTlNmRmxhZ3NWTlNOYW1lViRjbGFzcyNAKgAAAAAAABAQgAKAA1lJd2lEZWphVnXSFxgZGlokY2xhc3NuYW1lWCRjbGFzc2VzVk5TRm9udKIZG1hOU09iamVjdAgRGiQpMjdJTFFTWF5nbnd+hY6QkpSeo663vsEAAAAAAAABAQAAAAAAAAAcAAAAAAAAAAAAAAAAAAAAyg==" "$p"
      cmp -s "$p" "$p.old" || run /usr/bin/defaults import com.apple.Terminal "$p"
    else
      echo "Terminal profile 'Clear Dark' not saved yet; open it once in Terminal > Settings"
    fi
    rm -f "$p" "$p.old"
  '');

  programs.vscode.enable = true;
  programs.vscode.profiles.default.extensions = [];
  programs.vscode.package = if isDarwin then pkgs.vscode else
    pkgs.writeTextFile {
      name = "vscode-windows";
      executable = true;
      destination = "/bin/code";
      derivationArgs = {
        pname = "vscode";
        version = "1.1000.0"; # Placeholder version
        meta.mainProgram = "code";
      };
      text = ''
        #!/bin/sh
        '/mnt/c/Users/Andrea/AppData/Local/Programs/Microsoft VS Code/bin/code' "$@"
      '';
    };

  programs = {
    fish.shellInit = ''
      ${if !isDarwin then "source /home/andrea/.nix-profile/etc/profile.d/**.fish" else ""}
    '';
  };
  home.activation.sync-vscode = lib.mkIf (!isDarwin) (lib.hm.dag.entryAfter [ "writeBoundary" "installPackages" "git" ] ''

    WINDOWS_VSCODE_SETTINGS=/mnt/c/Users/Andrea/AppData/Roaming/Code/User/settings.json
    WINDOWS_VSCODE_KEYBINDINGS=/mnt/c/Users/Andrea/AppData/Roaming/Code/User/keybindings.json
    WINDOWS_VSCODE_EXTENSIONS=/mnt/c/Users/Andrea/.vscode/extensions/

    HM_VSCODE_SETTINGS=.config/Code/User/settings.json
    HM_VSCODE_KEYBINDINGS=.config/Code/User/keybindings.json
    HM_VSCODE_EXTENSIONS=.vscode/extensions

    backup_file_if_exists() {
      local file="$1"
      if [ -f "$file" ]; then
        cp "$file" "$file.backup-$(date +%Y%m%d-%H%M%S)"
      fi
    }

    # Backup existing config files
    backup_file_if_exists "$WINDOWS_VSCODE_SETTINGS"
    backup_file_if_exists "$WINDOWS_VSCODE_KEYBINDINGS"

    # Ensure target directories exist
    mkdir -p "$(dirname "$WINDOWS_VSCODE_SETTINGS")"
    mkdir -p "$(dirname "$WINDOWS_VSCODE_KEYBINDINGS")"

    # rm -f "$WINDOWS_VSCODE_SETTINGS" "$WINDOWS_VSCODE_KEYBINDINGS"

    # Copy config files
    cp -f "$HM_VSCODE_SETTINGS" "$WINDOWS_VSCODE_SETTINGS"
    cp -f "$HM_VSCODE_KEYBINDINGS" "$WINDOWS_VSCODE_KEYBINDINGS"

    chmod +w "$WINDOWS_VSCODE_SETTINGS" "$WINDOWS_VSCODE_KEYBINDINGS"

    # # Sync extensions
    # mkdir -p "$WINDOWS_VSCODE_EXTENSIONS"
    # for ext in $HM_VSCODE_EXTENSIONS; do
    #   dest=$WINDOWS_VSCODE_EXTENSIONS/$(basename "$ext")
    #   [ -e "$dest" ] || ${pkgs.rsync}/bin/rsync -aLv "$ext" "$dest"
    # done
  '');
}
