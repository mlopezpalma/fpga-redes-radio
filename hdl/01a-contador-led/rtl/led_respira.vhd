-- Contador libre, LED que parpadea y LED que «respira» con PWM (VHDL-2008).
-- Misma entidad y mismo comportamiento ciclo a ciclo que led_respira.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity led_respira is
    generic (
        N : positive := 25;   -- bits del contador
        W : positive := 8     -- bits del PWM
    );
    port (
        clk          : in  std_logic;
        rst          : in  std_logic;
        led_parpadeo : out std_logic;
        led_respira  : out std_logic
    );
end entity;

architecture rtl of led_respira is
    signal cuenta        : unsigned(N-1 downto 0) := (others => '0');
    signal rampa, brillo : unsigned(W-1 downto 0);
begin
    -- rampa lenta y triángulo, como los wire de la versión Verilog
    rampa  <= cuenta(N-2 downto N-1-W);
    brillo <= not rampa when cuenta(N-1) = '1' else rampa;

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                cuenta       <= (others => '0');
                led_parpadeo <= '0';
                led_respira  <= '0';
            else
                cuenta       <= cuenta + 1;
                led_parpadeo <= cuenta(N-1);
                led_respira  <= '1' when cuenta(W-1 downto 0) < brillo else '0';
            end if;
        end if;
    end process;
end architecture;
