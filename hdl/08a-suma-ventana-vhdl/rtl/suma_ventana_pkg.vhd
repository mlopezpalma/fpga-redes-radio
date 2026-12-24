-- clog2 para las anchuras: VHDL no tiene $clog2, se escribe una función
library ieee;
use ieee.std_logic_1164.all;

package suma_ventana_pkg is
  function clog2(n : positive) return natural;
end package;

package body suma_ventana_pkg is
  function clog2(n : positive) return natural is
    variable l : natural := 0;
  begin
    while 2**l < n loop
      l := l + 1;
    end loop;
    return l;
  end function;
end package body;
