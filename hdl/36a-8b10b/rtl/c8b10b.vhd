-- Codificador y decodificador 8b/10b (Widmer y Franaszek, 1983), la misma
-- entidad que c8b10b.v. Símbolo s(9 downto 0) = a b c d e i f g h j.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.dec_tabla_pkg.all;

entity c8b10b is
  port (
    clk, rst      : in  std_logic;
    ent_val       : in  std_logic;
    ent_k         : in  std_logic;
    ent_dato      : in  std_logic_vector(7 downto 0);
    cod_val       : out std_logic;
    cod           : out std_logic_vector(9 downto 0);
    cod_rd        : out std_logic;
    dec_ent_val   : in  std_logic;
    dec_ent       : in  std_logic_vector(9 downto 0);
    dec_val       : out std_logic;
    dec_dato      : out std_logic_vector(7 downto 0);
    dec_k         : out std_logic;
    err_cod       : out std_logic;
    err_disp      : out std_logic);
end entity;

architecture rtl of c8b10b is
  type t6_t is array (0 to 31) of std_logic_vector(5 downto 0);
  constant T6 : t6_t := (
    "100111", "011101", "101101", "110001", "110101", "101001", "011001", "111000",
    "111001", "100101", "010101", "110100", "001101", "101100", "011100", "010111",
    "011011", "100011", "010011", "110010", "001011", "101010", "011010", "111010",
    "110011", "100110", "010110", "110110", "001110", "101110", "011110", "101011");
  type t4_t is array (0 to 7) of std_logic_vector(3 downto 0);
  constant T4D : t4_t := ("1011", "1001", "0101", "1100", "1101", "1010", "0110", "1110");
  constant T4K : t4_t := ("1011", "0110", "1010", "1100", "1101", "0101", "1001", "0111");

  function unos(v : std_logic_vector) return natural is
    variable n : natural := 0;
  begin
    for i in v'range loop
      if v(i) = '1' then n := n + 1; end if;
    end loop;
    return n;
  end function;

  signal rd, rd_d, rd_ant : std_logic := '0';
  signal palabra : std_logic_vector(10 downto 0);
begin
  codificador : process (clk)
    variable x : natural range 0 to 31;
    variable y : natural range 0 to 7;
    variable k28, kx7, des6, rd6, alt, des4 : boolean;
    variable c6 : std_logic_vector(5 downto 0);
    variable c4 : std_logic_vector(3 downto 0);
  begin
    if rising_edge(clk) then
      x := to_integer(unsigned(ent_dato(4 downto 0)));
      y := to_integer(unsigned(ent_dato(7 downto 5)));
      k28 := ent_k = '1' and x = 28;
      kx7 := ent_k = '1' and y = 7 and (x = 23 or x = 27 or x = 29 or x = 30);
      c6 := "001111" when k28 else T6(x);
      des6 := unos(c6) /= 3;
      if rd = '1' and (des6 or x = 7) then c6 := not c6; end if;
      rd6 := (rd = '1') xor des6;
      alt := y = 7 and (kx7 or (not rd6 and (x = 17 or x = 18 or x = 20))
                            or (rd6 and (x = 11 or x = 13 or x = 14)));
      c4 := T4K(y) when k28 else "0111" when alt else T4D(y);
      des4 := unos(c4) = 3;
      if rd6 and (k28 or des4 or y = 3) then c4 := not c4; end if;
      if rst = '1' then
        rd <= '0';
        cod_val <= '0';
      else
        cod_val <= ent_val;
        if ent_val = '1' then
          cod <= c6 & c4;
          rd <= '1' when rd6 xor des4 else '0';
          cod_rd <= '1' when rd6 xor des4 else '0';
        end if;
      end if;
    end if;
  end process;

  decodificador : process (clk)
    variable n1 : natural range 0 to 10;
  begin
    if rising_edge(clk) then
      if dec_ent_val = '1' then
        palabra <= DEC_TABLA(to_integer(unsigned(dec_ent)));
      end if;
      n1 := unos(dec_ent);
      if rst = '1' then
        rd_d <= '0';
        dec_val <= '0';
      else
        dec_val <= dec_ent_val;
        if dec_ent_val = '1' then
          rd_ant <= rd_d;
          if n1 > 5 then rd_d <= '1'; elsif n1 < 5 then rd_d <= '0'; end if;
        end if;
      end if;
    end if;
  end process;

  dec_dato <= palabra(7 downto 0);
  dec_k <= palabra(8);
  err_cod <= not (palabra(10) or palabra(9));
  err_disp <= '1' when (palabra(10) or palabra(9)) = '1' and
                       ((rd_ant = '1' and palabra(9) = '0') or
                        (rd_ant = '0' and palabra(10) = '0')) else '0';
end architecture;
