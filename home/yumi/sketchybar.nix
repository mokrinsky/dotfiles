{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkEnableOption;

  plugins = "sketchybar/plugins";

  tailscaleIcons =
    pkgs.runCommand "sketchybar-tailscale-icons" { nativeBuildInputs = [ pkgs.python3 ]; }
      ''
        mkdir -p $out
        python3 - $out <<'EOF'
        import os, struct, sys, zlib

        out = sys.argv[1]
        LIT = (0xC8, 0xD3, 0xF5, 0xFF)    # fg
        UNLIT = (0x63, 0x6D, 0xA6, 0xFF)  # comment
        CLEAR = (0, 0, 0, 0)
        SCALE = 2

        def write_png(path, grid, scale=SCALE):
            """grid: rows of RGBA tuples; each cell becomes scale×scale pixels (1 = grid is already in pixels)."""
            width, height = len(grid[0]) * scale, len(grid) * scale
            raw = b""
            for row in grid:
                line = b"".join(bytes(px) * scale for px in row)
                raw += (b"\0" + line) * scale

            def chunk(kind, data):
                crc = zlib.crc32(kind + data) & 0xFFFFFFFF
                return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", crc)

            header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
            with open(path, "wb") as f:
                f.write(b"\x89PNG\r\n\x1a\n")
                f.write(chunk(b"IHDR", header))
                f.write(chunk(b"IDAT", zlib.compress(raw)))
                f.write(chunk(b"IEND", b""))

        def dots(lit):
            """3×3 grid of 3pt dots with 1pt gaps; lit = set of (row, col) drawn in LIT."""
            grid = [[CLEAR] * 11 for _ in range(11)]
            for r in range(3):
                for c in range(3):
                    color = LIT if (r, c) in lit else UNLIT
                    for y in range(3):
                        for x in range(3):
                            grid[r * 4 + y][c * 4 + x] = color
            return grid

        # "on": middle row + bottom middle, like the Tailscale logo
        write_png(os.path.join(out, "on.png"), dots({(1, 0), (1, 1), (1, 2), (2, 1)}))
        write_png(os.path.join(out, "off.png"), dots(set()))

        def circle(diameter_pt, color, ring_pt=None):
            """Antialiased disc (or ring of ring_pt thickness), in pixels at SCALE, 4×4 supersampled."""
            size = diameter_pt * SCALE
            r_out = size / 2
            r_in = r_out - ring_pt * SCALE if ring_pt else -1
            grid = []
            for y in range(size):
                row = []
                for x in range(size):
                    hits = 0
                    for sy in range(4):
                        for sx in range(4):
                            dx = x + (sx + 0.5) / 4 - r_out
                            dy = y + (sy + 0.5) / 4 - r_out
                            d = (dx * dx + dy * dy) ** 0.5
                            hits += r_in <= d <= r_out
                    row.append(color[:3] + (color[3] * hits // 16,))
                grid.append(row)
            return grid

        # Device status dots for the popup: online = filled green, offline = muted ring
        write_png(os.path.join(out, "dot_on.png"), circle(8, (0xC3, 0xE8, 0x8D, 0xFF)), scale=1)
        write_png(os.path.join(out, "dot_off.png"), circle(8, UNLIT, ring_pt=1.25), scale=1)
        EOF
      '';
in
{
  options.services.sketchybar.enable = mkEnableOption "Enable SketchyBar";
  config = mkIf config.services.sketchybar.enable {
    launchd.agents.sketchybar.config.EnvironmentVariables = {
      LANG = "en_US.UTF-8";
    };

    programs.sketchybar = {
      enable = true;
      configType = "lua";
      config =
        let
          configDir = "${config.xdg.configHome}/sketchybar";
        in
        ''
          package.path = package.path .. ";${configDir}/?.lua;${configDir}/?/init.lua;${configDir}/?/?.lua";

          sbar = require("sketchybar")

          sbar.begin_config()
          require("init")
          sbar.hotload(true)
          sbar.end_config()

          sbar.event_loop()
        '';
      service = {
        enable = true;
        errorLogFile = "${config.xdg.cacheHome}/sketchybar.log";
        outLogFile = "${config.xdg.cacheHome}/sketchybar.log";
      };
    };

    xdg.configFile = {
      "sketchybar/colors.lua" = {
        text = ''
          -- Tokyo Night (moon), https://github.com/folke/tokyonight.nvim/blob/main/lua/tokyonight/colors/moon.lua
          return {
            accent=0xe082aaff,          -- blue
            accent_bright=0xe065bcff,   -- blue1
            background=0xe0222436,      -- bg
            black = 0xff222436,         -- bg
            black_bright=0xe01e2030,    -- bg_dark
            blue = 0xff82aaff,          -- blue
            blue_bright = 0xe065bcff,   -- blue1
            cyan=0xe00db9d7,            -- blue2
            cyan_bright=0xe086e1fc,     -- cyan
            default = 0x80c8d3f5,       -- fg, 50%
            foreground=0xe0c8d3f5,      -- fg
            green = 0xffc3e88d,         -- green
            green_bright=0xe0c3e88d,    -- green
            grey = 0xff636da6,          -- comment
            magenta = 0xffc099ff,       -- magenta
            magenta_bright=0xe0c099ff,  -- magenta
            orange = 0xffff966c,        -- orange
            orange_bright=0xe0ff966c,   -- orange
            peach=0xe0ff966c,           -- orange
            pink=0xe0fca7ea,            -- purple
            red = 0xffff757f,           -- red
            red_bright = 0xe0ff757f,    -- red
            transparent = 0x00000000,
            white = 0xffc8d3f5,         -- fg
            white_bright=0xe0c8d3f5,    -- fg
            yellow = 0xffffc777,        -- yellow
            yellow_bright=0xe0ffc777,   -- yellow

            bar = {
                bg = 0x30222436,  -- bg with slight transparency
                border = 0xff2f334d,  -- bg_highlight
            },

            popup = {
                bg = 0xff1e2030,  -- bg_dark
                border = 0xff3b4261  -- fg_gutter
            },

            bg1 = 0xff1e2030,  -- bg_dark
            bg2 = 0xe02f334d,  -- bg_highlight

            with_alpha = function(color, alpha)
                if alpha > 1.0 or alpha < 0.0 then return color end
                return (color & 0x00ffffff) | (math.floor(alpha * 255.0) << 24)
            end,
          }
        '';
      };

      "sketchybar/icons.lua" = {
        text = ''
          local settings = require("settings")

          local icons = {
            nerdfont = {
              clock="󰥔 ",
              calendar="󰃭 ",
              keyboard="󰥻 ",

              clipboard = "Missing Icon",

              _battery = {
                _00 = "󰂎",
                _10 = "󰁺",
                _20 = "󰁻",
                _30 = "󰁼",
                _40 = "󰁽",
                _50 = "󰁾",
                _60 = "󰁿",
                _70 = "󰂀",
                _80 = "󰂁",
                _90 = "󰂂",
                _100 = "󰁹",
              },
              _battery_charging = {
                _00 = "󰢟 ",
                _10 = "󰢜 ",
                _20 = "󰂆 ",
                _30 = "󰂇 ",
                _40 = "󰂈 ",
                _50 = "󰢝 ",
                _60 = "󰂉 ",
                _70 = "󰢞 ",
                _80 = "󰂊 ",
                _90 = "󰂋 ",
                _100 = "󰂅 ",
              },
              _space = {
                _1 = " ",
                _2 = " ",
                _3 = "󰬼",
                _4 = " ",
                _5 = " ",
                _6 = "󰬿",
                _7 = "󰍡 ",
                _8 = "󰭁",
                _9 = " ",
              },
              wifi = {
                connected = "󰖩",
                disconnected = "󰖪",
                router = "Missing Icon"
              },
            },
          }
          return icons.nerdfont
        '';
      };

      "${plugins}/init.lua" = {
        text = ''
          local separator = require("separator")
          require("plugins.weather")
          require("plugins.workspace")
          require("plugins.datetime")
          require("plugins.wifi")
          require("plugins.tailscale")
          require("plugins.battery")
          require("plugins.language")
          require("plugins.spotify")

          -- divider in front of the right-hand group (added last = leftmost of the right items)
          separator("separator_right", "right")
        '';
      };

      "${plugins}/workspace.lua" = {
        text = ''
          local colors = require("colors")
          local settings = require("settings")
          local icons = require("icons")

          local query_workspaces = "aerospace list-workspaces --all --format '%{workspace}%{monitor-appkit-nsscreen-screens-id}' --json"
          local query_windows = "aerospace list-windows --monitor all --format '%{workspace}' --json"
          local query_visible = "aerospace list-workspaces --visible --monitor all --format '%{workspace}%{monitor-appkit-nsscreen-screens-id}' --json"
          local query_focused = "aerospace list-workspaces --focused"

          -- Root is used to handle event subscriptions
          local root = sbar.add("item", "root", { drawing = false })
          local workspaces = {}

          -- `drawing` can't be animated, so hidden workspaces stay drawn but collapse to width 0
          -- with a transparent icon; showing/hiding animates width + color.
          -- The width is animated on the icon, not the item: the icon keeps its own width otherwise.
          local SLOT = 26 -- width of a visible workspace, incl. icon padding
          local HIDDEN = colors.with_alpha(colors.white, 0.0)

          local function trim(s)
              return (tostring(s):match("^%s*(.-)%s*$"))
          end

          -- Show a workspace if it has windows, is focused, or is visible on some monitor
          local function updateVisibility()
              sbar.exec(query_windows, function(windows)
                  local occupied = {}
                  for _, w in ipairs(windows) do
                      occupied[w.workspace] = true
                  end

                  sbar.exec(query_focused, function(focused)
                      focused = trim(focused)
                      sbar.exec(query_visible, function(visible)
                          local visible_on = {}
                          for _, v in ipairs(visible) do
                              visible_on[v.workspace] = v["monitor-appkit-nsscreen-screens-id"]
                          end

                          sbar.animate("tanh", 15, function()
                              for index, workspace in pairs(workspaces) do
                                  local shown = occupied[index] or index == focused or visible_on[index] ~= nil
                                  local props = {
                                      icon = {
                                          width = shown and SLOT or 0,
                                          color = shown and colors.white or HIDDEN,
                                      },
                                  }
                                  if visible_on[index] then
                                      props.display = visible_on[index]
                                  end
                                  workspace:set(props)
                              end
                          end)
                      end)
                  end)
              end)
          end

          local function updateWorkspaceMonitor()
              sbar.exec(query_workspaces, function(entries)
                  for _, entry in ipairs(entries) do
                      local workspace = workspaces[entry.workspace]
                      if workspace then
                          workspace:set({ display = math.floor(entry["monitor-appkit-nsscreen-screens-id"]) })
                      end
                  end
              end)
          end

          sbar.exec(query_workspaces, function(entries)
              for _, entry in ipairs(entries) do
                  local index = entry.workspace

                  local workspace = sbar.add("item", "space." .. index, {
                      padding_left = 0,
                      padding_right = 0,
                      icon = {
                          color = HIDDEN,
                          width = 0, -- collapsed until updateVisibility()
                          font = {
                              family = settings.font_icon.text,
                              style = "Regular",
                              size = 12.0,
                          },
                          highlight_color = colors.blue_bright,
                          padding_left = 4,
                          padding_right = 0,
                          string = icons._space["_" .. index],
                      },
                      label = { drawing = false },
                  })
                  workspaces[index] = workspace

                  workspace:subscribe("aerospace_workspace_change", function(env)
                      sbar.animate("tanh", 50, function()
                          workspace:set({ icon = { highlight = env.FOCUSED_WORKSPACE == index } })
                      end)
                  end)
              end

              -- Workspace items are created asynchronously (after aerospace answers), so anything added
              -- to the left side in the meantime (e.g. the Spotify island) would end up before them.
              -- Put them back right after the weather divider, in aerospace order.
              local move, after = { "sketchybar" }, "separator_weather"
              for _, entry in ipairs(entries) do
                  local name = "space." .. entry.workspace
                  move[#move + 1] = "--move " .. name .. " after " .. after
                  after = name
              end
              sbar.exec(table.concat(move, " "))

              updateVisibility()
              updateWorkspaceMonitor()

              root:subscribe({ "aerospace_workspace_change", "front_app_switched" }, updateVisibility)
              root:subscribe("display_change", function()
                  updateWorkspaceMonitor()
                  updateVisibility()
              end)

              sbar.exec(query_focused, function(focused)
                  local workspace = workspaces[trim(focused)]
                  if workspace then
                      workspace:set({ icon = { highlight = true } })
                  end
              end)
          end)
        '';
      };

      "${plugins}/tailscale.lua" = {
        text = ''
          -- Tailscale widget: bar icon shows connection state, click opens a popup with
          -- tailnet name, devices (this device → online → offline) and a link to the admin console.
          -- Ported from https://github.com/garamnohhh/sketchybar-island/blob/main/plugins/ts.sh
          local colors = require("colors")
          local settings = require("settings")

          local MAX_DEVICES = 8
          local NAME_MAX = 16
          local ADMIN_URL = "https://login.tailscale.com/admin"
          local ICON = {
            on = "${tailscaleIcons}/on.png",
            off = "${tailscaleIcons}/off.png",
          }

          -- /usr/local/bin is not on the SketchyBar PATH, so probe known locations
          local function find_cli()
            for _, path in ipairs({
              "/opt/homebrew/bin/tailscale",
              "/usr/local/bin/tailscale",
              "/run/current-system/sw/bin/tailscale",
              "/Applications/Tailscale.app/Contents/MacOS/Tailscale",
            }) do
              local f = io.open(path, "r")
              if f then
                f:close()
                return path
              end
            end
          end

          local cli = find_cli()
          if not cli then return end

          -- perl alarm: don't let a hung daemon block the update
          local status_cmd = "perl -e 'alarm 5; exec @ARGV' \"" .. cli .. "\" status --json 2>/dev/null"

          local widget = sbar.add("item", "tailscale_widget", {
            position = "right",
            update_freq = 30,
            -- the logo is drawn as the icon's background image; the icon text stays empty
            icon = {
              string = "",
              width = 11,
              background = {
                drawing = true,
                color = colors.transparent,
                image = {
                  string = ICON.off,
                  scale = 0.5,
                  drawing = true,
                  corner_radius = 0,
                  border_width = 0,
                },
              },
            },
            label = { drawing = false },
            popup = { align = "right", height = 26 },
          })

          local popup = "popup." .. widget.name

          -- Popup layout: [key column | name / value column | right column], like the original:
          --   TAILSCALE                    tailnet
          --   status   connected
          --   ●        macbookpro         100.64.0.1
          --   ○        nas                   offline
          --   open     admin ↗
          -- A row has only two text slots (icon, label), so the device dot is a background image.
          -- NB: in sketchybar a text's `width` already includes its padding_left/right.
          --   W: popup width · PAD: outer margin · KEY_W: key column (incl. PAD)
          --   RIGHT_W: right column (incl. PAD), fits "100.110.229.87"; the name gets the rest
          local W, PAD, KEY_W, RIGHT_W = 320, 12, 64, 120
          local DOT = {
            on = "${tailscaleIcons}/dot_on.png",
            off = "${tailscaleIcons}/dot_off.png",
          }

          local function font(style)
            return { family = settings.font.text, style = style or "Regular", size = 12.0 }
          end

          local function add_item(name, props)
            props.position = popup
            props.width = W
            props.padding_left = 0
            props.padding_right = 0
            return sbar.add("item", widget.name .. "." .. name, props)
          end

          -- Row with a text key on the left and a value right after it ("status  connected")
          local function key_row(name, key, value)
            return add_item(name, {
              icon = {
                string = key,
                font = font(),
                color = colors.default,
                padding_left = PAD,
                padding_right = 0,
                width = KEY_W,
              },
              label = {
                string = value,
                font = font(),
                color = colors.default,
                align = "left",
                padding_left = 0,
                padding_right = PAD,
                width = W - KEY_W,
              },
            })
          end

          -- Device row: dot image in the key column, name in the middle, IP on the right
          local function device_row(name)
            return add_item(name, {
              drawing = false,
              background = {
                drawing = true,
                color = colors.transparent,
                image = {
                  string = DOT.off,
                  scale = 0.5,
                  drawing = true,
                  padding_left = PAD,
                  corner_radius = 0,
                  border_width = 0,
                },
              },
              icon = {
                font = font(),
                padding_left = KEY_W,
                padding_right = 0,
                width = W - RIGHT_W,
              },
              label = {
                font = font(),
                align = "right",
                padding_left = 0,
                padding_right = PAD,
                width = RIGHT_W,
              },
            })
          end

          local title_row = add_item("title", {
            icon = {
              string = "TAILSCALE",
              font = font("Bold"),
              color = colors.default,
              padding_left = PAD,
              padding_right = 0,
              width = KEY_W + 56,
            },
            label = {
              font = font(),
              color = colors.default,
              align = "right",
              padding_left = 0,
              padding_right = PAD,
              width = W - KEY_W - 56,
            },
          })
          local status_row = key_row("status", "status", "")
          local device_rows = {}
          for i = 1, MAX_DEVICES do
            device_rows[i] = device_row("dev." .. i)
          end
          local admin_row = key_row("admin", "open", "admin ↗")
          admin_row:subscribe("mouse.clicked", function()
            sbar.exec("open '" .. ADMIN_URL .. "'")
            widget:set({ popup = { drawing = false } })
          end)

          -- "hitagi.tail1234.ts.net." → "hitagi"
          local function host(peer)
            local dns = (peer.DNSName or ""):match("^([^.]+)")
            if dns and dns ~= "" then return dns end
            return peer.HostName or "?"
          end

          -- Shared "name-" prefix across all devices (e.g. "yumi-macbook", "yumi-iphone")
          local function common_prefix(names)
            if #names < 2 then return "" end
            local pre = names[1]
            for i = 2, #names do
              local n = names[i]
              local j = 0
              while j < #pre and j < #n and pre:sub(j + 1, j + 1) == n:sub(j + 1, j + 1) do
                j = j + 1
              end
              pre = pre:sub(1, j)
            end
            return pre:match("^(.*%-)") or ""
          end

          local function shorten(s)
            if utf8.len(s) and utf8.len(s) > NAME_MAX then
              return s:sub(1, utf8.offset(s, NAME_MAX) - 1) .. "…"
            end
            return s
          end

          local function collect(status)
            local self = status.Self or {}
            local peers = {}
            for _, p in pairs(status.Peer or {}) do
              peers[#peers + 1] = p
            end

            local names = { host(self) }
            for _, p in ipairs(peers) do names[#names + 1] = host(p) end
            local pre = common_prefix(names)

            local function display(p)
              local n = host(p)
              local short = n:sub(#pre + 1)
              return short ~= "" and short or n
            end

            local function device(p, is_self)
              return {
                name = display(p),
                ip = (p.TailscaleIPs or {})[1] or "",
                online = is_self or p.Online == true,
                self = is_self,
              }
            end

            local list = {}
            for _, p in ipairs(peers) do list[#list + 1] = device(p, false) end
            table.sort(list, function(a, b)
              if a.online ~= b.online then return a.online end
              return a.name < b.name
            end)
            table.insert(list, 1, device(self, true))
            return list
          end

          local function render(status)
            local running = type(status) == "table" and status.BackendState == "Running"

            widget:set({ icon = { background = { image = { string = running and ICON.on or ICON.off } } } })

            if not running then
              title_row:set({ label = { string = "" } })
              status_row:set({ label = { string = "off", color = colors.grey } })
              for _, row in ipairs(device_rows) do row:set({ drawing = false }) end
              return
            end

            title_row:set({ label = { string = (status.CurrentTailnet or {}).Name or "" } })
            status_row:set({ label = { string = "connected", color = colors.white } })

            local devices = collect(status)
            for i, row in ipairs(device_rows) do
              local d = devices[i]
              if not d then
                row:set({ drawing = false })
              else
                row:set({
                  drawing = true,
                  background = { image = { string = d.online and DOT.on or DOT.off } },
                  icon = {
                    string = shorten(d.name),
                    color = d.online and colors.white or colors.grey,
                    font = { style = d.self and "Bold" or "Regular" },
                  },
                  label = {
                    string = d.online and d.ip or "offline",
                    color = d.online and colors.default or colors.grey,
                  },
                })
              end
            end
          end

          -- On the macOS app, any CLI call brings up the system VPN tunnel (Network Extension)
          -- just to answer, so check the tunnel via scutil first and only ask the CLI when it is up.
          -- "No service" = CLI/tailscaled install without a system VPN profile: ask the CLI directly.
          local function update()
            sbar.exec("scutil --nc status Tailscale 2>&1 | head -1", function(out)
              local state = tostring(out):match("^%s*(%a+)")
              if state == "Connected" or state == "No" then
                sbar.exec(status_cmd, render)
              else
                render(nil)
              end
            end)
          end

          widget:subscribe({ "routine", "system_woke", "forced" }, update)
          widget:subscribe("mouse.clicked", function()
            widget:set({ popup = { drawing = "toggle" } })
            update()
          end)
          widget:subscribe("mouse.exited.global", function()
            widget:set({ popup = { drawing = false } })
          end)

          update()
        '';
      };

      "${plugins}/battery.lua" = {
        text = ''
          local icons = require("icons")
          local colors = require("colors")

          local battery_widget = sbar.add("item", "battery_widget", {
            position = "right",
            update_freq = 120,
          })

          local function update()
            sbar.exec("pmset -g batt", function(batt_info)
              local icon = "!"
              local iconset
              local bcolor

              if (string.find(batt_info, 'AC Power')) then
                iconset = icons._battery_charging
              else
                iconset = icons._battery
              end

              local found, _, charge = batt_info:find("(%d+)%%")
              if found then
                charge = tonumber(charge)
                if charge == 100 then
                  icon = iconset._100
                  bcolor = colors.default
                elseif charge > 90 then
                  icon = iconset._90
                  bcolor = colors.cyan_bright
                elseif charge > 80 then
                  icon = iconset._80
                  bcolor = colors.cyan_bright
                elseif charge > 70 then
                  icon = iconset._70
                  bcolor = colors.blue_bright
                elseif charge > 60 then
                  icon = iconset._60
                  bcolor = colors.blue_bright
                elseif charge > 50 then
                  icon = iconset._50
                  bcolor = colors.green_bright
                elseif charge > 40 then
                  icon = iconset._40
                  bcolor = colors.green_bright
                elseif charge > 30 then
                  icon = iconset._30
                  bcolor = colors.yellow_bright
                elseif charge > 20 then
                  icon = iconset._20
                  bcolor = colors.orange_bright
                elseif charge > 10 then
                  icon = iconset._10
                  bcolor = colors.red_bright
                else
                  icon = iconset._0
                  bcolor = colors.default
                end
              else
                icon = iconset._0
                bcolor = colors.default
              end

              battery_widget:set({
                icon = {
                  color = bcolor,
                  string = icon,
                },
                label = {
                  color = bcolor,
                  string = charge .. "%",
                },
              })
            end)
          end

          battery_widget:subscribe({"routine", "power_source_change", "system_woke"}, update)
        '';
      };

      "${plugins}/wifi.lua" = {
        text = ''
          local colors = require("colors")
          local icons = require("icons")

          local wifi_widget = sbar.add("item", "wifi_widget", {
            drawing = true,
            position = "right",
            updates = true,
          })

          local function update()
            sbar.exec("sudo ipconfig setverbose 1")
            sbar.exec("ipconfig getsummary en0", function(wifi_info)
              local ssid
              ssid = wifi_info:match(" SSID : ([^\n]+)") or ""
              if ssid ~= "" then
                wifi_widget:set({
                  icon = {
                    string = icons.wifi.connected,
                    color = colors.blue_bright,
                  },
                  label = {
                    string = ssid,
                    color = colors.blue_bright,
                  },
                })
              else
                wifi_widget:set({
                  icon = {
                    string = icons.wifi.disconnected,
                    color = colors.red_bright,
                  },
                  label = {
                    string = "Disconnected",
                    color = colors.red_bright,
                  },
                })
              end
            end)
          end

          update()

          wifi_widget:subscribe("wifi_change", update)
        '';
      };

      "${plugins}/datetime.lua" = {
        text = ''
          local icons = require("icons")
          local colors = require("colors")

          local time_widget = sbar.add("item", "time_widget", {
            position = "right",
            update_freq = 5,
            icon = icons.clock,
          })

          local date_widget = sbar.add("item", "date_widget", {
            position = "right",
            update_freq = 60,
            icon = icons.calendar,
          })

          local function time_update()
            local hour = tonumber(os.date('%H'))
            local color

            if hour >= 5 and hour <= 9 then
              color = colors.cyan_bright
            elseif hour >= 10 and hour <= 11 then
              color = colors.blue_bright
            elseif hour >= 12 and hour <= 16 then
              color = colors.green_bright
            elseif hour >= 17 and hour <= 18 then
              color = colors.magenta_bright
            elseif (hour >= 19 and hour <= 20) or (hour == 0) then
              color = colors.orange_bright
            elseif hour >= 0 and hour <= 4 then
              color = colors.red_bright
            else
              color = colors.default
            end

            time_widget:set({ icon = { color = color }, label = { color = color, string = os.date('%H:%M') } })
          end

          local function date_update()
            local date = os.date("%b %d")
            date_widget:set({ label = date })
          end

          time_update()

          date_widget:subscribe("routine", date_update)
          date_widget:subscribe("forced", date_update)

          time_widget:subscribe("routine", time_update)
        '';
      };

      "${plugins}/language.lua" = {
        text = ''
          local colors = require("colors")
          local icons = require("icons")

          local language_event = sbar.add("event", "language_event", "com.apple.Carbon.TISNotifySelectedKeyboardInputSourceChanged")

          local language_widget = sbar.add("item", "language_widget", {
            position = "right",
            updates = true,
            icon = icons.keyboard,
          })

          local function update()
            sbar.exec("defaults read ~/Library/Preferences/com.apple.HIToolbox.plist AppleSelectedInputSources | grep 'KeyboardLayout Name'", function(lang_info)
              local value = lang_info:match('^.+ = "?(.-)"?;?%s*$')
              local mapping = {
                ["U.S."] = "US",
                ["ABC"] = "US",
                ["RussianWin"] = "RU",
              }
              language_widget:set({ label = mapping[value] })
            end)
          end

          update()

          language_widget:subscribe("language_event", update)
        '';
      };

      "${plugins}/spotify.lua" = {
        text = ''
          -- Spotify island (left side, after the workspaces, behind a divider):
          --   [ EQ  spotify  artist – track ] with a progress fill behind it.
          -- EQ: bouncing while playing, a pause sign (‖) while paused, flat when nothing plays.
          -- Ported (Spotify only, no popup or controls) from https://github.com/garamnohhh/sketchybar-island/blob/main/plugins/media.sh
          local colors = require("colors")
          local settings = require("settings")
          local separator = require("separator")

          -- ── Layout (pt). In sketchybar a text's `width` already includes its padding. ──
          local APP = "spotify"
          local EDGE = 8     -- inner margin at both ends of the island
          local APP_W = 60   -- "spotify" (7 × 7.2) + 8 gap
          local TITLE_W = 230
          local TITLE_MAX = 31 -- chars that fit in TITLE_W at 12pt JetBrains Mono
          -- EQ: three 2pt bars, 2pt apart, 8pt before the app name
          local EQ = { { pl = EDGE, pr = 2 }, { pl = 0, pr = 2 }, { pl = 0, pr = 8 } }
          local EQ_W = EDGE + 2 + 2 + 2 + 2 + 2 + 8
          -- whole island width (the fill is computed from it)
          local ISLAND_W = EQ_W + APP_W + TITLE_W + EDGE
          -- The fill runs from divider to divider: it reaches out over the dividers' 8pt paddings
          -- (separator.lua) on both sides, so FILL_INSET is negative.
          local SEP_PAD = 8
          local FILL_INSET = -SEP_PAD
          local FILL_MAX = ISLAND_W + 2 * SEP_PAD

          -- EQ bar heights. Bars keep a common bottom line: a bar of height h sits at y_offset (h - 10) / 2,
          -- so heights are even numbers (odd ones would make the bottom wobble by half a point).
          local EQ_FRAMES = { { 4, 8, 6 }, { 8, 6, 10 }, { 6, 10, 4 }, { 10, 6, 8 }, { 6, 8, 10 } }
          local EQ_PAUSE = { 10, 0, 10 } -- ‖ (a 0 bar is drawn 2pt high and transparent: background height 0 means "full height")
          local TICK = 0.5                -- seconds per EQ frame; the progress fill advances on the same tick

          local function font()
              return { family = settings.font.text, style = "Regular", size = 12.0 }
          end

          local function shorten(s, max)
              if utf8.len(s) and utf8.len(s) > max then
                  return s:sub(1, utf8.offset(s, max) - 1) .. "…"
              end
              return s
          end

          -- ── Bar items. position = "left": the first added is the leftmost. ──
          -- Everything starts hidden; it shows up only while Spotify is running (see set_visible).
          -- dividers on both sides of the island (the closing one is added after the title)
          local sep = separator("spotify_separator", "left", { drawing = false })

          -- The progress fill goes first so it is drawn below everything else. It takes no space:
          -- padding_left moves it back to the left divider, padding_right returns the cursor to the island's left edge.
          -- All three values are whole points and never animated: a fractional sum ≠ 0 would push
          -- every item after it by a pixel back and forth.
          local fill = sbar.add("item", "spotify.fill", {
              position = "left",
              drawing = false,
              icon = { drawing = false },
              label = { string = "", width = 0, padding_left = 0, padding_right = 0 },
              padding_left = 0,
              padding_right = 0,
              background = {
                  drawing = true,
                  color = colors.with_alpha(colors.accent, 0.25),
                  height = 38, -- same as the dividers
                  corner_radius = 0,
              },
          })

          local eq = {}
          for i = 1, 3 do
              eq[i] = sbar.add("item", "spotify.eq." .. i, {
                  position = "left",
                  padding_left = EQ[i].pl,
                  padding_right = EQ[i].pr,
                  icon = { drawing = false },
                  label = { string = "", width = 2, padding_left = 0, padding_right = 0 },
                  drawing = false,
                  background = { drawing = true, color = colors.bg2, height = 2, y_offset = -4, corner_radius = 0 },
              })
          end

          local title = sbar.add("item", "spotify.title", {
              position = "left",
              drawing = false,
              padding_left = 0,
              padding_right = 0,
              icon = {
                  string = APP,
                  font = font(),
                  color = colors.default,
                  width = APP_W,
                  padding_left = 0,
                  padding_right = 8,
              },
              label = {
                  string = "—",
                  font = font(),
                  color = colors.white,
                  align = "left",
                  width = TITLE_W + EDGE,
                  padding_left = 0,
                  padding_right = EDGE,
              },
          })

          local sep_end = separator("spotify_separator_end", "left", { drawing = false })

          local visible = false
          local function set_visible(v)
              if v == visible then return end
              visible = v
              for _, it in ipairs({ sep, eq[1], eq[2], eq[3], title, sep_end }) do
                  it:set({ drawing = v })
              end
          end

          -- ── EQ ──
          local function eq_bars(heights, color)
              for i = 1, 3 do
                  local h = heights[i]
                  if h > 0 then
                      eq[i]:set({ background = { color = color, height = h, y_offset = (h - 10) // 2 } })
                  else
                      eq[i]:set({ background = { color = colors.transparent, height = 2, y_offset = -4 } })
                  end
              end
          end

          -- ── Progress fill ──
          local function set_fill(ratio)
              local w = math.floor(FILL_MAX * math.max(0, math.min(1, ratio)) + 0.5)
              if w <= 0 then
                  fill:set({ drawing = false })
                  return
              end
              fill:set({
                  drawing = true,
                  label = { width = w },
                  padding_left = FILL_INSET,
                  padding_right = -(FILL_INSET + w),
              })
          end

          -- ── Playback ticker: EQ frames + progress between polls. Runs only while playing. ──
          local state = { status = "none" }
          local ticker, ticks = 0, 0 -- ticker generation; ticks since the last poll

          local function ticker_start()
              ticker = ticker + 1
              local gen, frame = ticker, 1
              local function tick()
                  if gen ~= ticker then return end
                  eq_bars(EQ_FRAMES[frame], colors.accent)
                  frame = frame % #EQ_FRAMES + 1
                  if state.dur > 0 then
                      set_fill((state.pos + ticks * TICK) / state.dur)
                  end
                  ticks = ticks + 1
                  sbar.delay(TICK, tick)
              end
              tick()
          end

          local function ticker_stop()
              ticker = ticker + 1
          end

          -- ── Spotify ──
          -- `tell application "Spotify"` would launch it, so check it is running first.
          local QUERY = [[osascript <<'EOF'
          if application "Spotify" is running then
            tell application "Spotify"
              if player state is stopped then return "stopped"
              set t to current track
              return (player state as string) & tab & (artist of t) & tab & (name of t) & tab & ((player position) as integer) & tab & ((duration of t) div 1000)
            end tell
          end if
          return "none"
          EOF]]

          local function render(new)
              local was_playing = state.status == "playing"
              state = new
              ticks = 0

              -- "none" = Spotify is not running: hide the island (and keep polling to notice it start)
              set_visible(new.status ~= "none")

              if new.status == "playing" then
                  local text = new.artist ~= "" and (new.artist .. " – " .. new.name) or new.name
                  title:set({ label = { string = shorten(text, TITLE_MAX) }, update_freq = 2 })
                  if not was_playing then ticker_start() end
                  return
              end

              ticker_stop()
              if new.status == "paused" then
                  local text = new.artist ~= "" and (new.artist .. " – " .. new.name) or new.name
                  title:set({ label = { string = shorten(text, TITLE_MAX) }, update_freq = 10 })
                  eq_bars(EQ_PAUSE, colors.default)
                  set_fill(new.dur > 0 and new.pos / new.dur or 0)
              else
                  title:set({ label = { string = "—" }, update_freq = 5 })
                  eq_bars({ 2, 2, 2 }, colors.bg2)
                  set_fill(0)
              end
          end

          local function parse(out)
              out = tostring(out):gsub("%s+$", "")
              if out == "stopped" then return { status = "stopped", dur = 0 } end
              local f = {}
              for field in (out .. "\t"):gmatch("([^\t]*)\t") do f[#f + 1] = field end
              if #f < 5 then return { status = "none", dur = 0 } end
              return {
                  status = f[1],
                  artist = f[2],
                  name = f[3],
                  pos = tonumber(f[4]) or 0,
                  dur = tonumber(f[5]) or 0,
              }
          end

          local function refresh()
              sbar.exec(QUERY, function(out) render(parse(out)) end)
          end

          -- ── Events ──
          -- Spotify broadcasts a distributed notification on play/pause/track change.
          -- NB: sketchybar delivers a notification only to the first event registered for it — never
          -- register this notification again under another event name, that one would never fire.
          sbar.add("event", "spotify_change", "com.spotify.client.PlaybackStateChanged")
          title:subscribe({ "routine", "system_woke", "forced", "spotify_change" }, refresh)

          refresh()
        '';
      };

      "${plugins}/weather.lua" = {
        text = ''
          local colors = require("colors")
          local settings = require("settings")

          -- Weather chip: condition word (icon slot, dimmed) + temperature (label), from wttr.in
          local URL = "https://wttr.in/Sofia?format=%t+%C"

          local function font(style)
              return { family = settings.font.text, style = style or "Regular", size = 12.0 }
          end

          local weather = sbar.add("item", "widgets.weather", {
              position = "left",
              icon = { string = "…", font = font(), color = colors.default },
              label = { string = "…°", font = font("Semibold") },
              padding_left = 6,
              padding_right = 6,
              update_freq = 600, -- 10 min
          })

          -- Divider between weather and workspaces
          require("separator")("separator_weather", "left")

          -- wttr.in condition ("Patchy light rain with thunder", "Partly cloudy", …) → one word.
          -- First match wins, so the more specific/severe conditions go first.
          local CONDITIONS = {
              { "thunder", "stormy" },
              { "storm", "stormy" },
              { "blizzard", "snowy" },
              { "snow", "snowy" },
              { "sleet", "snowy" },
              { "ice", "icy" },
              { "freezing", "icy" },
              { "rain", "rainy" },
              { "drizzle", "rainy" },
              { "shower", "rainy" },
              { "fog", "foggy" },
              { "mist", "misty" },
              { "haze", "hazy" },
              { "overcast", "overcast" },
              { "cloud", "cloudy" },
              { "sun", "sunny" },
              { "clear", "clear" },
          }

          local function describe(condition)
              local c = condition:lower()
              for _, rule in ipairs(CONDITIONS) do
                  if c:find(rule[1], 1, true) then
                      return rule[2]
                  end
              end
              return c
          end

          local function refresh()
              sbar.exec("curl -s '" .. URL .. "'", function(out)
                  local temp, condition = tostring(out):match("([%+%-]?%d+°C)%s+([^\n]+)")
                  if not temp then
                      return
                  end
                  weather:set({
                      icon = { string = describe(condition) },
                      label = { string = temp },
                  })
              end)
          end

          weather:subscribe({ "routine", "system_woke" }, refresh)
          refresh()
        '';
      };

      "sketchybar/bar.lua" = {
        text = ''
          local colors = require("colors")

          sbar.bar({
            height = 40,
            color = colors.bar.bg,
            margin = 10,
            corner_radius = 10,
            sticky = true,
            padding_right = 10,
            padding_left = 10,
            topmost = "window",
            -- y_offset = 30,
            border_color = colors.bar.border,
            border_width = 1,
            shadow = false,
            blur_radius = 30,
          })
        '';
      };

      "sketchybar/separator.lua" = {
        text = ''
          local colors = require("colors")

          -- Thin vertical divider between widget groups: the background of a 1pt-wide empty label,
          -- with 8pt of space on each side.
          -- NB: not `width = 1` on the item — that sets the whole footprint (paddings included) to 1pt,
          -- and the line then gets drawn 8pt into the next item.
          -- separator(name, position[, extra item properties])
          return function(name, position, props)
            local item = {
              position = position,
              padding_left = 8,
              padding_right = 8,
              icon = { drawing = false },
              label = { string = "", width = 1, padding_left = 0, padding_right = 0 },
              background = {
                drawing = true,
                color = colors.bar.border,
                height = 38,
                corner_radius = 0,
              },
            }
            for k, v in pairs(props or {}) do item[k] = v end
            return sbar.add("item", name, item)
          end
        '';
      };

      "sketchybar/default.lua" = {
        text = ''
          local colors = require("colors")
          local settings = require("settings")

          sbar.default({
            background = {
              border_color = colors.accent_bright,
              border_width = 0,
              color = colors.transparent,
              corner_radius = 6,
              height = settings.height,
              image = {
                corner_radius = 9,
                border_color = colors.grey,
                border_width = 1
              }
            },
            icon = {
              font = {
                family = settings.font_icon.text,
                style = settings.font_icon.style_map["Bold"],
                size = settings.font_icon.size
              },
              color = colors.white,
              highlight_color = colors.bg1,
              padding_left = 0,
              padding_right = 0,
            },
            label = {
              font = {
                family = settings.font.text,
                style = settings.font.style_map["Semibold"],
                size = settings.font.size
              },
              color = colors.white,
              padding_left = settings.paddings,
              padding_right = settings.paddings,
            },
            popup = {
              align = "center",
              background = {
                border_width = 0,
                corner_radius = 6,
                color = colors.popup.bg,
                shadow = { drawing = true },
              },
              blur_radius = 50,
              y_offset = 5
            },
            padding_left = 4,
            padding_right = 4,
            scroll_texts = true,
            updates = "on",
          })
        '';
      };

      "sketchybar/settings.lua" = {
        text = ''
          return {
            font = {
              text = "JetBrainsMono Nerd Font",
              numbers = "JetBrainsMono Nerd Font",
              size = 13.0,
              style_map = {
                ["Regular"] = "Regular",
                ["Semibold"] = "Semibold",
                ["Bold"] = "Bold",
                ["Heavy"] = "Heavy",
                ["Black"] = "Black",
              },
            },
            font_icon = {
              text = "Symbols Nerd Font Mono",
              numbers = "Symbols Nerd Font Mono",
              size = 13.0,
              style_map = {
                ["Regular"] = "Regular",
                ["Semibold"] = "Semibold",
                ["Bold"] = "Bold",
                ["Heavy"] = "Heavy",
                ["Black"] = "Black",
              },
            },
            height = 24,
            paddings = 8,
            group_paddings = 5,

            -- Standard sizes for consistency
            icon_size = 15.0,
            label_size = 12.0,
            padding = {
              icon_item = {
                icon = {
                  padding_left = 12,
                  padding_right = 12,
                },
              },
              icon_label_item = {
                icon = {
                  padding_left = 8,
                  padding_right = 0,
                },
                label = {
                  padding_left = 6,
                  padding_right = 8,
                }
              }
            }
          }
        '';
      };

      "sketchybar/init.lua" = {
        text = ''
          require("bar")
          require("default")
          require("plugins")
        '';
      };
    };
  };
}
