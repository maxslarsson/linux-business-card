{
  lib,
  runCommand,
  kicad,
}:
let
  name = "linux-business-card";

  src = lib.fileset.toSource {
    root = ../../../hardware;
    fileset = ../../../hardware;
  };

  # kicad-cli without the GUI or the stock libraries; the design embeds every symbol and footprint it uses.
  kicad-cli = kicad.base;
in
runCommand "${name}-hardware"
  {
    nativeBuildInputs = [ kicad-cli ];

    meta = {
      description = "Fabrication outputs for the Linux business card";
      inherit (kicad.meta) platforms broken;
    };
  }
  ''
    export HOME=$TMPDIR
    cp -r --no-preserve=mode ${src} hardware
    cd hardware
    mkdir -p $out/gerbers

    # Reports only. Add --exit-code-violations to fail the build on violations.
    kicad-cli sch erc --severity-all -o $out/erc.rpt ${name}.kicad_sch
    kicad-cli pcb drc --severity-all --schematic-parity -o $out/drc.rpt ${name}.kicad_pcb

    kicad-cli sch export pdf -o $out/schematic.pdf ${name}.kicad_sch
    kicad-cli sch export bom -o $out/bom.csv ${name}.kicad_sch
    kicad-cli pcb export gerbers --board-plot-params -o $out/gerbers ${name}.kicad_pcb
    kicad-cli pcb export drill -o $out/gerbers ${name}.kicad_pcb
  ''
