require "shellwords"

class RexReviewer < Formula
  desc "Review Git diffs and send inline feedback to coding agents in Rex"
  homepage "https://github.com/germsvel/rex-reviewer"
  url "https://github.com/germsvel/rex-reviewer.git",
      tag:      "v0.1.0",
      revision: "b58925dd0bf249639e146d0a3bd6522b8d057ec9"
  license "MIT"

  def install
    libexec.install "rex_reviewer"

    # The opt path survives upgrades. Never write to a user's config at brew install time.
    target = Shellwords.escape((opt_libexec/"rex_reviewer").to_s)
    (bin/"rex-reviewer").write <<~SH
      #!/bin/sh
      set -eu
      target=#{target}
      config=${XDG_CONFIG_HOME:-"$HOME/.config"}/rex
      link=$config/rex_reviewer

      usage() {
        echo 'Usage: rex-reviewer install | uninstall'
      }

      if [ "$#" -ne 1 ]; then
        usage >&2
        exit 2
      fi
      case "$1" in
        -h|--help) usage; exit 0 ;;
        install|uninstall) ;;
        *) usage >&2; exit 2 ;;
      esac

      case "$config" in
        /*) ;;
        *) echo 'Expected an absolute Rex config path.' >&2; exit 1 ;;
      esac

      # Compare link text, not resolved paths: a development checkout may
      # point at the same files, and a broken symlink is still user data.
      # A sentinel keeps command substitution from stripping trailing newlines.
      if [ -L "$link" ] && [ "$(readlink -n "$link" && printf .)" = "$target." ]; then
        if [ "$1" = uninstall ]; then
          rm "$link"
          echo "Removed $link"
          exit 0
        fi
        echo "Already linked: $link"
      elif [ -L "$link" ] || [ -e "$link" ]; then
        echo "Refusing to change an existing file, directory or unrelated link: $link" >&2
        exit 1
      elif [ "$1" = uninstall ]; then
        echo "No link at $link"
        exit 0
      else
        mkdir -p "$config"
        ln -s "$target" "$config/"
        echo "Linked $link"
      fi

      echo "If not already configured, add this to $config/init.lua:"
      echo '  require("rex_reviewer").setup { key = "ctrl+shift+r" }'
      echo 'Then run: rex config check && rex config reload'
    SH
    (bin/"rex-reviewer").chmod 0755
  end

  def caveats
    <<~EOS
      Run rex-reviewer install to link the module beside your Rex config.
      It prints the setup line but does not edit init.lua.

      Before removing the formula, remove the setup line, reload Rex,
      then run rex-reviewer uninstall to remove the link.
    EOS
  end

  test do
    ENV["XDG_CONFIG_HOME"] = (testpath/"config with spaces").to_s
    config = testpath/"config with spaces/rex"
    link = config/"rex_reviewer"
    config.mkpath
    (config/"init.lua").write "-- existing config\n"

    2.times { system bin/"rex-reviewer", "install" }
    assert_equal opt_libexec/"rex_reviewer", link.readlink
    assert_path_exists link/"init.lua"
    assert_path_exists link/"block.lua"
    2.times { system bin/"rex-reviewer", "uninstall" }
    refute_predicate link, :symlink?
    assert_equal "-- existing config\n", (config/"init.lua").read

    helper = (bin/"rex-reviewer").to_s.shellescape
    assert_refused = lambda do
      %w[install uninstall].each do |action|
        assert_match "Refusing", shell_output("#{helper} #{action} 2>&1", 1)
      end
    end

    checkout = testpath/"other checkout"
    checkout.mkpath
    [checkout, testpath/"missing", Pathname.new("#{opt_libexec}/rex_reviewer\n")].each do |target|
      link.make_symlink target
      assert_refused.call
      assert_equal target, link.readlink
      link.unlink
    end
    assert_empty checkout.children

    link.write "existing file"
    assert_refused.call
    assert_equal "existing file", link.read
    link.unlink

    link.mkpath
    assert_refused.call
    assert_empty link.children
  end
end
