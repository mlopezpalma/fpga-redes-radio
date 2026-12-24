-- Envoltorio de simulación: el mismo módulo con N = 12 y W = 4.
library ieee;
use ieee.std_logic_1164.all;

entity led_respira_prueba is
    port (
        clk          : in  std_logic;
        rst          : in  std_logic;
        led_parpadeo : out std_logic;
        led_respira  : out std_logic
    );
end entity;

architecture rtl of led_respira_prueba is
begin
    u : entity work.led_respira
        generic map (N => 12, W => 4)
        port map (clk => clk, rst => rst,
                  led_parpadeo => led_parpadeo, led_respira => led_respira);
end architecture;
