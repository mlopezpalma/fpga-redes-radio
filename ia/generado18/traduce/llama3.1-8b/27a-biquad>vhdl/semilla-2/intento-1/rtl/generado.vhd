library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity biquad is
    Generic (
        W : integer := 16; -- bits de x e y
        C : integer := 18  -- bits de los coeficientes
    );
    Port ( 
        clk     : in  STD_LOGIC;
        rst     : in  STD_LOGIC;       -- borra los estados y la validez
        val_ent : in  STD_LOGIC;       -- hay muestra a la entrada
        x       : in  SIGNED (W-1 downto 0); 
        b0      : in  SIGNED (C-2 downto -2);
        b1      : in  SIGNED (C-2 downto -2);
        b2      : in  SIGNED (C-2 downto -2);
        a1      : in  SIGNED (C-2 downto -2);
        a2      : in  SIGNED (C-2 downto -2);
        modo    : in  STD_LOGIC;       -- 0 redondea, 1 trunca hacia 0
        re      : in  STD_LOGIC;       -- realimentación del error
        sat     : in  STD_LOGIC;       -- 1 satura, 0 da la vuelta
        val_sal : out STD_LOGIC;
        y       : out SIGNED (W-1 downto 0); 
        desb    : out STD_LOGIC
    );
end biquad;

architecture Behavioral of biquad is

    -- etapa 1: línea de retardo de la entrada x[n], x[n-1], x[n-2]
    signal x0, x1, x2 : SIGNED (W-1 downto 0);
    signal v1          : STD_LOGIC;

    -- etapa 2: parte no recursiva (tres productos), fuera del lazo
    signal ff         : SIGNED (WA-1 downto -1);
    signal v2         : STD_LOGIC;

    -- etapa 3: el lazo. y[n-1] = y; y[n-2] = y2; e1, e2 errores anteriores
    signal y2          : SIGNED (W-1 downto 0);
    signal e1, e2     : SIGNED (FC+1 downto -1);
    constant FC        : integer := C - 2;
    constant WA        : integer := W + C + 3; 
    constant WS        : integer := WA + 1 - FC;
    constant MAXI      : SIGNED (W-1 downto 0) := (others => '1');
    constant MINI      : SIGNED (W-1 downto 0) := (others => '0');
    signal suma        : SIGNED (WA+1 downto -FC);
    signal desv        : SIGNED (FC+1 downto -FC);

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
            v1 <= rst ? '0' : val_ent;
        end if;
    end process;

    -- etapa 2: parte no recursiva (tres productos), fuera del lazo
    process(clk)
    begin
        if rising_edge(clk) then
            if v1 = '1' then
                ff <= b0 * x0 + b1 * x1 + b2 * x2;
            end if;
            v2 <= rst ? '0' : v1;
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
                suma <= ff - a1 * y - a2 * y2;
                if modo = '1' then
                    desv <= to_signed(1, FC+1);
                else
                    desv <= (others => '0');
                end if;
                suma <= signed(suma) + desv;
                e1 <= (signed(suma(FC-1 downto -FC)) - signed(desv(FC+1 downto -FC))) * 2**FC;
            end if;
            val_sal <= rst ? '0' : v2;
        end if;
    end process;

end Behavioral;
