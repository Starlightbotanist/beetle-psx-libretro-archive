SECTIONS
{
   spyro_winding_budget = 0x80811ff8;
   /* Leave the earlier frame stub and its parameter available to a state
      restored while the stub is still running. */
   spyro_geometry_param = 0x808123fc;
   . = 0x80812400;
   .text : { *(.text) }
   /DISCARD/ : { *(*) }
}
