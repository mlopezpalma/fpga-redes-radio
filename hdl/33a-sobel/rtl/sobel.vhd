-- Filtro de Sobel en flujo: la misma entidad que sobel.v (latencia de 4 ciclos).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sobel is
  generic (ANCHO : integer := 160; BPP : integer := 8);
  port (
    clk, rst, val_e, sof_e : in  std_logic;
    pix_e                  : in  std_logic_vector(BPP-1 downto 0);
    val_s, sof_s           : out std_logic;
    pix_s                  : out std_logic_vector(BPP-1 downto 0));
end entity;

architecture rtl of sobel is
  constant G : integer := BPP + 3;
  signal vv, sv, dv : std_logic;
  signal v : std_logic_vector(9*BPP-1 downto 0);
  signal gx, gy : signed(G-1 downto 0) := (others => '0');
  signal v3, s3, d3 : std_logic := '0';
  function p(v : std_logic_vector; k : integer) return signed is
  begin
    return signed(resize(unsigned(v((k+1)*BPP-1 downto k*BPP)), G));
  end function;
begin
  u_ventana : entity work.ventana3x3
    generic map (ANCHO => ANCHO, BPP => BPP)
    port map (clk => clk, rst => rst, val_e => val_e, sof_e => sof_e,
              pix_e => pix_e, val_s => vv, sof_s => sv, dentro => dv, ventana => v);

  proceso : process (clk)
    variable m : unsigned(G downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 3: los dos gradientes
      gx <= (p(v, 2) + shift_left(p(v, 5), 1) + p(v, 8))
          - (p(v, 0) + shift_left(p(v, 3), 1) + p(v, 6));
      gy <= (p(v, 6) + shift_left(p(v, 7), 1) + p(v, 8))
          - (p(v, 0) + shift_left(p(v, 1), 1) + p(v, 2));
      v3 <= vv and not rst;
      s3 <= sv;
      d3 <= dv;
      -- etapa 4: |Gx| + |Gy| y saturación
      m := resize(unsigned(abs gx), G + 1) + resize(unsigned(abs gy), G + 1);
      if d3 = '0' then
        pix_s <= (others => '0');
      elsif m > 2**BPP - 1 then
        pix_s <= (others => '1');
      else
        pix_s <= std_logic_vector(m(BPP-1 downto 0));
      end if;
      val_s <= v3 and not rst;
      sof_s <= s3;
    end if;
  end process;
end architecture;
