-- Maestro I2S (30a) en VHDL-2008: misma entidad y mismo comportamiento
-- ciclo a ciclo que i2s.v. Trama de 64 periodos de bclk, MSB primero,
-- un periodo después del cambio de lrck; bclk es un registro.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity i2s is
  generic (
    W   : positive := 24;                    -- bits de muestra (<= 32)
    DIV : positive := 4                      -- ciclos de clk por medio bclk
  );
  port (
    clk, rst : in  std_logic;
    izq, der : in  signed(W-1 downto 0);
    pide     : out std_logic;
    bclk     : out std_logic;
    lrck     : out std_logic;
    sd_out   : out std_logic;
    sd_in    : in  std_logic;
    izq_rx   : out signed(W-1 downto 0);
    der_rx   : out signed(W-1 downto 0);
    val_rx   : out std_logic
  );
end entity;

architecture rtl of i2s is
  signal cnt    : natural range 0 to DIV-1 := 0;
  signal b      : unsigned(5 downto 0);
  signal tx, rx : std_logic_vector(63 downto 0);
  signal bc     : std_logic;
  signal armado : std_logic;
begin
  bclk <= bc;

  process (clk)
    variable bn    : unsigned(5 downto 0);
    variable rxn   : std_logic_vector(63 downto 0);
    variable carga : std_logic_vector(63 downto 0);
  begin
    if rising_edge(clk) then
      pide   <= '0';
      val_rx <= '0';
      bn  := b + 1;
      rxn := rx(62 downto 0) & sd_in;
      carga := (others => '0');                 -- muestra arriba en su ranura
      carga(63 downto 64-W) := std_logic_vector(izq);
      carga(31 downto 32-W) := std_logic_vector(der);
      if rst = '1' then
        cnt <= 0;  bc <= '0';  b <= (others => '1');  lrck <= '1';
        sd_out <= '0';  tx <= (others => '0');  armado <= '0';
      else
        cnt <= 0 when cnt = DIV-1 else cnt + 1;
        if cnt = DIV-1 then
          bc <= not bc;
          if bc = '1' then                     -- flanco de bajada: emite
            b      <= bn;
            lrck   <= bn(5);
            sd_out <= tx(63);
            tx     <= carga when bn = 0 else tx(62 downto 0) & '0';
            pide   <= '1' when bn = 0 else '0';
          else                                  -- flanco de subida: lee
            rx <= rxn;
            if b = 0 then
              armado <= '1';
              if armado = '1' then
                izq_rx <= signed(rxn(63 downto 64-W));
                der_rx <= signed(rxn(31 downto 32-W));
                val_rx <= '1';
              end if;
            end if;
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture;
