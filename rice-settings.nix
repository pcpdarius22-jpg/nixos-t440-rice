{
  # The one file intended for normal tuning after installation.

  audio = {
    rate = 48000;
    # Stable music-production default for the i5-4300U. Set this to 1024 if a
    # project is unusually heavy and you care more about stability than latency.
    studioQuantum = 512;
    safeQuantum = 1024;
  };

  # Extra apps that are not needed every day.
  optionalApps = {
    qpwgraph = false;
  };

  # Small disk swap file, used only after zram is full.
  swap = {
    enable = true;
    sizeMiB = 4096;
  };
}
