{pkgs, ...}: {
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      cursor.size = 24;
      keyboard.layout = "us";
      # The greeter only draws a wallpaper with the "Synced" scheme, which
      # requires a complete palette here (built-in schemes clear the wallpaper).
      # Palette matches the Noctalia shell's colors (~/.config/noctalia/colors.json).
      appearance = {
        scheme = "Synced";
        wallpaper = {
          path = "${../../wallpapers/tux.jpeg}";
          fill_mode = "crop";
        };
        palette = {
          primary = "#fff59b";
          on_primary = "#0e0e43";
          secondary = "#a9aefe";
          on_secondary = "#0e0e43";
          tertiary = "#9bfece";
          on_tertiary = "#0e0e43";
          error = "#fd4663";
          on_error = "#0e0e43";
          surface = "#070722";
          on_surface = "#f3edf7";
          surface_variant = "#11112d";
          on_surface_variant = "#7c80b4";
          outline = "#21215f";
          shadow = "#070722";
          hover = "#9bfece";
          on_hover = "#0e0e43";
        };
      };
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
    };
  };
}
