library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity biquad is
    generic (
        W : integer := 16;                     -- bits de x e y
        C : integer := 18                      -- bits de los coeficientes
    );
    port (
        clk : in std_logic;
        rst : in std_logic;                   -- borra los estados y la validez
        val_ent : in std_logic;               -- hay muestra a la entrada
        x : in signed(W-1 downto 0);
        b0, b1, b2, a1, a2 : in signed(C-1 downto 0);
        modo : in std_logic;                   -- 0 redondea, 1 trunca hacia 0
        re : in std_logic;                     -- realimentación del error
        sat : in std_logic;                    -- 1 satura, 0 da la vuelta
        val_sal : out std_logic;
        y : out signed(W-1 downto 0);          -- y[n], que es también y[n-1]
        desb : out std_logic                   -- y no cabía en W bits
    );
end entity biquad;

architecture Behavioral of biquad is
    constant FC : integer := C - 2;                -- bits fraccionarios de los coef.
    constant WA : integer := W + C + 3;            -- cinco productos sin desbordar
    constant WS : integer := WA + 1 - FC;          -- bits que quedan tras redondear
    constant MAXI : signed(W-1 downto 0) := to_signed(2**(W-1)-1, W);
    constant MINI : signed(W-1 downto 0) := to_signed(-2**(W-1), W);

    signal x0, x1, x2 : signed(W-1 downto 0);
    signal v1, v2 : std_logic;
    signal ff : signed(WA-1 downto 0);
    signal y2 : signed(W-1 downto 0);
    signal e1, e2 : signed(FC+1 downto 0);
    signal acc : signed(WA-1 downto 0);
    signal desv : signed(WA+1 downto 0);
    signal s : signed(WS-1 downto 0);
    signal e : signed(FC+1 downto 0);
    signal fuera : std_logic;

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
            v2 <= rst and not val_ent;
        end if;
    end process;

    -- etapa 3: el lazo. y[n-1] = y; y[n-2] = y2; e1, e2 errores anteriores
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
                y2 <= (others => '0');
                e1 <= (others => '0');
                e2 <= (others => '0');
                desb <= '0';
            elsif v2 = '1' then
                acc <= ff - a1 * y - a2 * y2 + (re ? 2 * e1 - e2 : to_signed(0, WA));
                if acc(WA-1) = '1' then
                    desv <= to_signed(2**FC - 1, WS);
                else
                    desv <= (others => '0');
                end if;
                s <= resize(acc + desv, WS);
                e <= signed(resize(s(FC+1 downto 0), FC+1));
                y <= resize(s(WS-1) or not s(WS-1) and MAXI, W) when sat = '1' else s(W-1 downto 0);
                y2 <= y;
                e1 <= e;
                e2 <= e1;
                desb <= (s(WS-1) xor (others => '0'));
            end if;
            val_sal <= rst and not v2;
        end if;
    end process;

end architecture Behavioral;
