library IEEE;
use IEEE.NUMERIC_STD.ALL;

entity biquad is
    Generic (
        W : natural := 16; -- bits de x e y
        C : natural := 18 -- bits de los coeficientes
    );
    Port ( 
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;       -- borra los estados y la validez
        val_ent : in STD_LOGIC;   -- hay muestra a la entrada
        x : in signed(W-1 downto 0);
        b0 : in signed(C-1 downto 0);
        b1 : in signed(C-1 downto 0);
        b2 : in signed(C-1 downto 0);
        a1 : in signed(C-1 downto 0);
        a2 : in signed(C-1 downto 0);
        modo : in STD_LOGIC;      -- 0 redondea, 1 trunca hacia 0
        re : in STD_LOGIC;        -- realimentación del error
        sat : in STD_LOGIC;       -- 1 satura, 0 da la vuelta
        val_sal : out STD_LOGIC;
        y : out signed(W-1 downto 0);         -- y[n], que es también y[n-1]
        desb : out STD_LOGIC -- y no cabía en W bits
    );
end biquad;

architecture Behavioral of biquad is

    constant FC : natural := C - 2;                -- bits fraccionarios de los coef.
    constant WA : natural := W + C + 3;            -- cinco productos sin desbordar
    constant WS : natural := WA + 1 - FC;          -- bits que quedan tras redondear
    constant MAXI : signed(W-1 downto 0) := (others => '1');
    constant MINI : signed(W-1 downto 0) := (others => '0');

    signal x0, x1, x2 : signed(W-1 downto 0);
    signal v1, v2 : STD_LOGIC;
    signal ff : signed(WA-1 downto 0);
    signal y2 : signed(W-1 downto 0);
    signal e1, e2 : signed(FC+1 downto 0);

begin

    -- etapa 1: línea de retardo de la entrada x[n], x[n-1], x[n-2]
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                x0 <= (others => '0');
                x1 <= (others => '0');
                x2 <= (others => '0');
            elsif val_ent = '1' then
                x0 <= x;
                x1 <= x0;
                x2 <= x1;
            end if;

            v1 <= rst and not val_ent;
        end if;
    end process;

    -- etapa 2: parte no recursiva (tres productos), fuera del lazo
    process(clk)
    begin
        if rising_edge(clk) then
            if v1 = '1' then
                ff <= b0 * x0 + b1 * x1 + b2 * x2;
            end if;

            v2 <= rst and not v1;
        end if;
    end process;

    -- etapa 3: el lazo. y[n-1] = y; y[n-2] = y2; e1, e2 errores anteriores
    process(clk)
    begin
        if rising_edge(clk) then
            if v2 = '1' then
                if modo = '0' and s(WS-1 downto 0)(WS-1) = '1' then
                    y <= MINI;
                elsif modo = '1' then
                    y <= s(W-1 downto 0);
                else
                    y <= (others => 'X');
                end if;

                y2 <= y;
                e1 <= e;
                e2 <= e1;
                desb <= s(WS-1) /= s(WS-1 downto W);
            end if;

            val_sal <= rst and not v2;
        end if;
    end process;

    -- calculo de errores
    process(clk)
    begin
        if rising_edge(clk) then
            if re = '1' then
                ef <= (signed(2 * e1 - e2))(WA-1 downto 0);
            else
                ef <= (others => '0');
            end if;
        end if;
    end process;

end Behavioral;
