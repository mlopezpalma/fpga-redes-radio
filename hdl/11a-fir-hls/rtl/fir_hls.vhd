-- Envoltorio del FIR que genera Vitis HLS (rtl/hls/fir.vhd): nombres y reset del libro.
library ieee;
use ieee.std_logic_1164.all;

entity fir_hls is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;                      -- síncrono, activo a nivel alto
        x_dato   : in  std_logic_vector(15 downto 0);
        x_valido : in  std_logic;
        x_listo  : out std_logic;
        y_dato   : out std_logic_vector(15 downto 0);
        y_valido : out std_logic;
        y_listo  : in  std_logic
    );
end entity;

architecture rtl of fir_hls is
    signal rst_n : std_logic;
begin
    rst_n <= not rst;
    nucleo : entity work.fir
        port map (
            ap_clk => clk, ap_rst_n => rst_n,
            x_TDATA => x_dato, x_TVALID => x_valido, x_TREADY => x_listo,
            y_TDATA => y_dato, y_TVALID => y_valido, y_TREADY => y_listo
        );
end architecture;
