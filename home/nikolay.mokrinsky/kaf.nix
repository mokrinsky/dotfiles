{
  config,
  inputs,
  ...
}:
{
  programs.kaf = {
    inherit (config.garden.profiles.workstation) enable;
    clusters = inputs.dictionary.rc.kaf_clusters;
  };
}
