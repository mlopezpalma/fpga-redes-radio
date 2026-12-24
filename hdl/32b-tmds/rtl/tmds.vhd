-- Codificador TMDS de DVI 1.0 en VHDL-2008: la misma entidad y el mismo
-- comportamiento ciclo a ciclo que rtl/tmds.v (dos etapas, latencia 2).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tmds is
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    de  : in  std_logic;
    c   : in  std_logic_vector(1 downto 0);
    d   : in  std_logic_vector(7 downto 0);
    q   : out std_logic_vector(9 downto 0));
end entity;

architecture rtl of tmds is
  function unos(v : std_logic_vector) return natural is
    variable n : natural := 0;
  begin
    for i in v'range loop
      if v(i) = '1' then n := n + 1; end if;
    end loop;
    return n;
  end function;

  signal qm1 : std_logic_vector(8 downto 0);
  signal n1q : natural range 0 to 8;
  signal de1 : std_logic;
  signal c1  : std_logic_vector(1 downto 0);
  signal cnt : integer range -16 to 15 := 0;
begin
  -- etapa 1: mínimo de transiciones
  process (clk)
    variable usa_xnor : boolean;
    variable qm : std_logic_vector(8 downto 0);
  begin
    if rising_edge(clk) then
      usa_xnor := unos(d) > 4 or (unos(d) = 4 and d(0) = '0');
      qm(0) := d(0);
      for i in 1 to 7 loop
        if usa_xnor then
          qm(i) := qm(i-1) xnor d(i);
        else
          qm(i) := qm(i-1) xor d(i);
        end if;
      end loop;
      if usa_xnor then qm(8) := '0'; else qm(8) := '1'; end if;
      qm1 <= qm;
      n1q <= unos(qm(7 downto 0));
      if rst = '1' then
        de1 <= '0';
        c1  <= "00";
      else
        de1 <= de;
        c1  <= c;
      end if;
    end if;
  end process;

  -- etapa 2: equilibrio de continua
  process (clk)
    variable dif, disp : integer range -16 to 15;
    variable inv : boolean;
    variable sel : std_logic_vector(1 downto 0);
  begin
    if rising_edge(clk) then
      if rst = '1' or de1 = '0' then
        cnt <= 0;
        if rst = '1' then sel := "00"; else sel := c1; end if;
        case sel is
          when "00"   => q <= "1101010100";
          when "01"   => q <= "0010101011";
          when "10"   => q <= "0101010100";
          when others => q <= "1010101011";
        end case;
      else
        dif := 2 * n1q - 8;
        if cnt = 0 or dif = 0 then
          inv := qm1(8) = '0';
        else
          inv := (cnt > 0 and dif > 0) or (cnt < 0 and dif < 0);
        end if;
        -- disparidad del carácter que sale: datos, bit 8 y bit 9
        if inv then disp := 1 - dif; else disp := dif - 1; end if;
        if qm1(8) = '1' then disp := disp + 1; else disp := disp - 1; end if;
        cnt <= cnt + disp;
        if inv then
          q <= '1' & qm1(8) & not qm1(7 downto 0);
        else
          q <= '0' & qm1(8) & qm1(7 downto 0);
        end if;
      end if;
    end if;
  end process;
end architecture;
