library IEEE;
use IEEE.STD_LOGIC;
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
end aleatorizador;

architecture Behavioral of aleatorizador is

    signal r : STD_LOGIC_VECTOR (6 downto 0);
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= "11110111";
                y_val <= '0';
            else
                if carga = '1' then
                    r <= semilla;
                elsif x_val = '1' then
                    if autosinc = '1' then
                        if deshacer = '1' then
                            r <= x & "0000000";
                        else
                            r <= (x ^ ((r(3) xor r(6)) and x)) & "0000000";
                        end if;
                    else
                        r <= (r(5 downto 0) & (x ^ (r(3) xor r(6))));
                    end if;
                end if;
                y_val <= x_val and (not carga);
            end if;
            y <= (r(3) xor r(6));
        end if;
    end process;

end Behavioral;
