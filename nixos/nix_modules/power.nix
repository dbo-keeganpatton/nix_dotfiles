# Battery tuning that only bites on battery. AC keeps full performance so
# plugged-in gaming is untouched (gamemode still forces the performance
# governor on top of this when a game runs, even on battery).
#
# The NVIDIA dGPU already runtime-suspends when idle (power/control=auto),
# so no finegrained nvidia power management is needed. RUNTIME_PM_ON_AC is
# "auto" on both profiles so the idle dGPU can power down (it wakes on demand).
{ ... }:
{
  services.tlp = {
    enable = true;
    settings = {
      CPU_DRIVER_OPMODE_ON_AC          = "active";
      CPU_DRIVER_OPMODE_ON_BAT         = "active";

      CPU_SCALING_GOVERNOR_ON_AC       = "powersave";   # intel_pstate: EPP does the work
      CPU_SCALING_GOVERNOR_ON_BAT      = "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC     = "balance_performance";   # kernel default; "performance" ran hot/loud at idle
      CPU_ENERGY_PERF_POLICY_ON_BAT    = "balance_power";

      CPU_BOOST_ON_AC                  = 1;
      CPU_BOOST_ON_BAT                 = 0;
      CPU_HWP_DYN_BOOST_ON_AC          = 1;
      CPU_HWP_DYN_BOOST_ON_BAT         = 0;

      PCIE_ASPM_ON_AC                  = "default";
      PCIE_ASPM_ON_BAT                 = "powersupersave";

      RUNTIME_PM_ON_AC                 = "auto";   # lets the idle dGPU suspend; it wakes on demand for games
      RUNTIME_PM_ON_BAT                = "auto";
    };
  };
}
