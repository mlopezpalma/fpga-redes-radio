library ieee;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity media_exp is
    Generic (
        W : natural := 16;   -- bits de x e y, con signo
        K : natural := 4;    -- alfa = 2^-K
        G : natural := 4     -- bits de guarda (fracción de acc)
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        x   : in signed(W-1 downto -W+1);  -- x con signo
        x_val: in STD_LOGIC;                -- válido
        y   : out signed(W-1 downto -W+1);  -- y con signo
        y_val: out STD_LOGIC                 -- válido
    );
end media_exp;

architecture Behavioral of media_exp is

    signal acc : signed(W+G-1 downto -W-G+1);  -- y·2^G, entre MIN·2^G y MAX·2^G
    signal v1 : std_logic;                     -- valor de x_val en el ciclo anterior
    signal dif : signed(W+G downto -W-G);
    signal red : signed(W+G-1 downto -W-G);

begin

    process(clk)
        variable temp_acc : signed(W+G-1 downto -W-G+1);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc <= (others => '0');
                v1  <= '0';
                y_val <= '0';
            else
                if x_val = '1' then
                    dif <= signed(x(W-1 downto -W+1) & std_logic_vector(unsigned('0') & to_unsigned(G, G)));
                    temp_acc := acc + (dif srl K);   -- srl aritmético: dif es signed

                v1  <= x_val;
                y_val <= v1;

            end if;
            red <= temp_acc + (signed(std_logic_vector(unsigned('0') & to_unsigned((G-1), G))));
            acc <= temp_acc;                     -- redondeo al más cercano
            y <= red srl G; 
        end if;
    end process;
end Behavioral;
