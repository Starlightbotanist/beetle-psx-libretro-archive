SECTIONS
{
   spyro_winding_budget = 0x80811ff8;
   /* Leave the earlier frame stub and its parameter available to a state
      restored while the stub is still running. */
   spyro_geometry_param = 0x808127fc;
   . = 0x80812800;
   .text : { *(.text) }
   ASSERT(. <= 0x80812ffc, "Spyro geometry overlaps widescreen")
   spyro_ws_param = 0x80812ffc;
   .widescreen 0x80813000 : { *(.widescreen) }
   /DISCARD/ : { *(*) }
}
