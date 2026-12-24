library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity mac is
    generic (
        WA   : natural := 16;  -- bits de a (con signo)
        WB   : natural := 16;  -- bits de b (con signo)
        WACC : natural := 40   -- bits del acumulador: WA + WB + bits de guarda
    );
    Port (
        clk      : in STD_LOGIC;
        rst      : in STD_LOGIC;
        en       : in STD_LOGIC;   -- hay una pareja (a, b) válida
        clr      : in STD_LOGIC;   -- primera pareja de una suma nueva
        a        : in signed(WA-1 downto 0);
        b        : in signed(WB-1 downto 0);
        acc      : out signed(WACC-1 downto 0);
        val      : out STD_LOGIC
    );
end mac;

architecture Behavioral of mac is

    -- etapa 1: registros de entrada (AREG y BREG del DSP)
    signal ar, br : signed(WA-1 downto 0);
    signal en1, clr1 : STD_LOGIC;

begin

    process(clk)
    begin
        if rising_edge(clk) then
            -- registra a y b
            ar <= a;
            br <= b;

            -- sincroniza en y clr
            en1  <= rst ? '0' : en;
            clr1 <= clr;
        end if;
    end process;

    -- etapa 2: producto de WA + WB bits (MREG)
    signal p : signed(WA+WB-1 downto 0);
    signal en2, clr2 : STD_LOGIC;

begin

    process(clk)
    begin
        if rising_edge(clk) then
            -- calcula el producto
            p <= ar * br;

            -- sincroniza en y clr
            en2  <= rst ? '0' : en1;
            clr2 <= clr1;
        end if;
    end process;

    -- etapa 3: acumulador (PREG); clr carga el producto en vez de sumarlo
    signal acc_reg : signed(WACC-1 downto 0);
begin

    process(clk)
    begin
        if rising_edge(clk) then
            -- inicializa acc a cero si se produce un reset
            if rst = '1' then
                acc <= to_signed(0, WACC);
                acc_reg <= (others => '0');
            else
                -- suma p al acumulador si no se produce un clr y en está activo
                if (en2 = '1') and not (clr2 = '1') then
                    acc <= resize(signed(acc) + signed(p), WACC);
                end if;
                -- actualiza el registro de acumulador
                acc_reg <= std_logic_vector(resize(signed(acc), WACC));
            end if;

            -- sincroniza el valor de val
            val <= rst ? '0' : en2;
        end if;
    end process;

end Behavioral;
