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

    signal r : UNSIGNED (6 downto 0);
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= to_unsigned(127, 8);
                y_val <= '0';
            else
                if carga = '1' then
                    r <= unsigned(semilla);
                elsif x_val = '1' then
                    if autosinc = '1' then
                        if deshacer = '1' then
                            r <= to_unsigned(unsigned(x) & "00000000", 8);
                        else
                            r <= to_unsigned((unsigned(x) XOR unsigned((r(3) XOR r(6)) AND x)), 8);
                        end if;
                    else
                        r <= to_unsigned(((r(5 downto 0) & (unsigned(x) XOR unsigned(r(3) XOR r(6))))), 8);
                    end if;
                end if;
                y_val <= x_val and (not carga);
            end if;
            y <= (r(3) xor r(6)) (0); -- Se pone el paréntesis para indicar que se trata de una operación lógica
        end if;
    end process;

end Behavioral;
