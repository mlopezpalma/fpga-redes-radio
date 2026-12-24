-- Máximo 2x2 con paso 2 en flujo: la misma entidad que maxpool2.v (ver el .v).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity maxpool2 is
  generic (ANCHO : integer := 26; C : integer := 4);
  port (
    clk, rst, val_e, sof_e : in  std_logic;
    pix_e                  : in  std_logic_vector(8*C-1 downto 0);
    val_s, sof_s           : out std_logic;
    pix_s                  : out std_logic_vector(8*C-1 downto 0));
end entity;

architecture rtl of maxpool2 is
  constant MW : integer := ANCHO / 2;
  subtype pal is std_logic_vector(8*C-1 downto 0);
  type memoria is array (0 to MW-1) of pal;
  signal mem : memoria := (others => (others => '0'));
  function mayor(a, b : pal) return pal is
    variable r : pal;
  begin
    for n in 0 to C-1 loop
      if unsigned(a(8*n+7 downto 8*n)) > unsigned(b(8*n+7 downto 8*n)) then
        r(8*n+7 downto 8*n) := a(8*n+7 downto 8*n);
      else
        r(8*n+7 downto 8*n) := b(8*n+7 downto 8*n);
      end if;
    end loop;
    return r;
  end function;
  signal col : integer range 0 to ANCHO-1 := 0;
  signal impar, prim, v1, s1 : std_logic := '0';
  signal izq, h1, rd : pal := (others => '0');
begin
  -- etapa 1: máximo horizontal; la línea par lo escribe, la impar lo lee
  etapa1 : process (clk)
    variable cc : integer range 0 to ANCHO-1;
    variable f : std_logic;
    variable pareja : boolean;
  begin
    if rising_edge(clk) then
      v1 <= '0';
      if val_e = '1' then
        cc := 0 when sof_e = '1' else col;
        f := '0' when sof_e = '1' else impar;
        pareja := (cc mod 2 = 1) and (cc < 2*MW);
        if cc mod 2 = 0 then izq <= pix_e; end if;
        if pareja and f = '0' then mem(cc / 2) <= mayor(izq, pix_e); end if;
        if pareja and f = '1' then
          rd <= mem(cc / 2);
          h1 <= mayor(izq, pix_e);
          v1 <= '1';
          s1 <= prim;
          prim <= '0';
        end if;
        if sof_e = '1' then prim <= '1'; end if;
        if cc = ANCHO-1 then
          col <= 0; impar <= not f;
        else
          col <= cc + 1; impar <= f;
        end if;
      end if;
      if rst = '1' then col <= 0; impar <= '0'; v1 <= '0'; prim <= '0'; end if;
    end if;
  end process;
  -- etapa 2: máximo vertical
  etapa2 : process (clk)
  begin
    if rising_edge(clk) then
      if v1 = '1' then pix_s <= mayor(rd, h1); sof_s <= s1; end if;
      val_s <= '0' when rst = '1' else v1;
    end if;
  end process;
end architecture;
