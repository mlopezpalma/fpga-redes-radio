library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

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
    constant MINI : signed(W-1 downto 0) := to_signed(-(2**(W-1)), W);

    signal x0, x1, x2 : signed(W-1 downto 0) := (others => '0');
    signal v1, v2 : std_logic;
    signal ff : signed(WA-1 downto 0);
    signal y2 : signed(W-1 downto 0) := (others => '0');
    signal e1, e2 : signed(FC+1 downto 0) := (others => '0');
    signal ef : signed(WA-1 downto 0);
    signal acc : signed(WA-1 downto 0);
    signal desv : signed(WA+1 downto 0);
    signal suma : signed(WS-1 downto 0);
    signal e : signed(FC+1 downto 0);
    signal fuera : std_logic;

begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                x0 <= (others => '0');
                x1 <= (others => '0');
                x2 <= (others => '0');
                v1 <= '0';
                y2 <= (others => '0');
                e1 <= (others => '0');
                e2 <= (others => '0');
                desb <= '0';
            elsif val_ent = '1' then
                x0 <= x;
                x1 <= x0;
                x2 <= x1;
                v1 <= '1';
            end if;

            if v1 = '1' then
                ff <= b0 * x0 + b1 * x1 + b2 * x2;
                v2 <= '1';
            end if;

            if v2 = '1' then
                acc <= ff - a1 * y - a2 * y2;
                ef <= re ? (2 * e1 - e2) : (others => '0');
                desv <= modo ? ((acc(WA-1)) ? to_signed(2**FC - 1, WS) : to_signed(0, WS))
                                 : to_signed(2**(FC-1), WS);
                suma <= acc + desv;
                e <= signed(resize(suma(WA+1 downto FC), C+2));
                fuera <= not (suma(WS-1) = suma(WS-1 downto W));

                if (fuera and sat = '1') then
                    y <= (e(WA-1)) ? MINI : MAXI;
                else
                    y <= signed(resize(suma(WA-1 downto 0), W));
                end if;

                y2 <= y;
                e1 <= e;
                e2 <= e1;
                desb <= fuera;
            end if;

            val_sal <= not (rst = '1');
        end if;
    end process;

end architecture Behavioral;
