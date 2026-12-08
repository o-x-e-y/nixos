# Each renders one document for both Claude Code and ../../dsh.
{ pkgs, boxdUser }:
let
  skill = dir: import dir { inherit pkgs; };
in
{
  coach = skill ./coach;
  pathe = skill ./pathe;
  ortec = skill ./ortec;
  route = skill ./route;
  boxd = import ./boxd {
    inherit pkgs;
    user = boxdUser;
  };
  ledger = skill ./ledger;
  fontys = skill ./fontys;
  fontys-coach = skill ./fontys-coach;
  typst-writer = skill ./typst-writer;
  canvas = skill ./canvas;
  pr-followup = skill ./pr-followup;
}
