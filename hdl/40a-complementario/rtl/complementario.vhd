-- Filtro complementario (40a) en VHDL-2008: la misma entidad y el mismo
-- comportamiento ciclo a ciclo que complementario.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity complementario is
  generic (K : natural := 8);           -- 1 − α = 2^-K
  port (
    clk, rst, val_ent : in  std_logic;
    w, b0   : in  signed(15 downto 0);
    z       : in  signed(31 downto 0);
    val_sal : out std_logic;
    theta   : out signed(31 downto 0)
  );
end entity;

architecture rtl of complementario is
  constant FS : natural := 16;
  constant MEDIO : signed(47 downto 0) := shift_left(to_signed(1, 48), K - 1);
  signal th, thp, e, cor : signed(47 downto 0);
  signal wc : signed(16 downto 0);
begin
  wc  <= resize(w, 17) - resize(b0, 17);
  thp <= th + shift_left(resize(wc, 48), FS);
  e   <= shift_left(resize(z, 48), FS) - thp;
  cor <= shift_right(e + MEDIO, K);              -- aritmético: signed

  process (clk) begin
    if rising_edge(clk) then
      val_sal <= '0';
      if rst = '1' then
        th <= (others => '0');
      elsif val_ent = '1' then
        th <= thp + cor;
        val_sal <= '1';
      end if;
    end if;
  end process;
  theta <= th(47 downto 16);
end architecture;
