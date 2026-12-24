library IEEE;
use IEEE.STD_LOGIC.ALL;
use IEEE.NUMERIC_STD.ALL;

entity aleatorizador is
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        carga : in STD_LOGIC;
        semilla : in STD_LOGIC_VECTOR (6 downto 0);
        autosinc : in STD_LOGIC;
        deshacer : in STD_LOGIC;
        x_val : in STD_LOGIC;
        x : in STD_LOGIC;
        y : out STD_LOGIC;
        y_val : out STD_LOGIC
    );
end entity aleatorizador;

architecture Behavioral of aleatorizador is

    signal r : unsigned (6 downto 0) := to_unsigned(127, 7);
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= to_unsigned(127, 7);
                y_val <= '0';
            else
                if carga = '1' then
                    r <= semilla;
                elsif x_val = '1' then
                    if autosinc = '1' then
                        r <= unsigned(x) & r (5 downto 0) xor unsigned'(x and not r(6));
                    else
                        r <= unsigned(x) & r (5 downto 0);
                    end if;
                end if;

                y_val <= x_val AND NOT carga;
            end if;

            y <= x xor (r(3) XOR r(6));
        end if;
    end process;
end Behavioral;
