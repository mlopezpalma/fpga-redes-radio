library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pid is
    generic (
        W    : integer := 16;            -- bits de cons, med y u
        C    : integer := 18;            -- bits de las ganancias
        F    : integer := 12;            -- bits fraccionarios de las ganancias
        FD   : integer := 2;             -- filtro de la derivada: α = 2^-FD
        UMAX : integer := 1000;          -- límite de la salida
        WA   : integer := 48             -- bits del integrador
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        en  : in std_logic;              -- una muestra nueva
        aw  : in std_logic;              -- antiwindup activo
        cons: in signed(W-1 downto 0);
        med : in signed(W-1 downto 0);
        kp  : in signed(C-1 downto 0);
        ki  : in signed(C-1 downto 0);
        kd  : in signed(C-1 downto 0);
        u   : out signed(W-1 downto 0);
        sat : out std_logic;             -- u está en el límite
        val : out std_logic              -- u nueva
    );
end pid;

architecture Behavioral of pid is
    constant WP : integer := W + 1 + C;  -- bits de un producto
    constant L  : signed(WA-1 downto 0) := to_signed(UMAX, WA) sll F;
    
    signal e       : signed(W+1 downto 0);
    signal de      : signed(W-1 downto 0);
    signal med_ant : signed(W-1 downto 0);
    signal prod    : signed(WP-1 downto 0);
    signal pt      : signed(WA+1 downto 0);
    signal acc     : signed(WA-1 downto 0);
    signal dfil    : signed(WP-1 downto 0);
    signal sat_alto, sat_bajo : std_logic;
    signal fase    : unsigned(4 downto 0);

    signal ma      : signed(W+1 downto 0);
    signal mb      : signed(C-1 downto 0);
    signal para    : std_logic;
    signal suma    : signed(WA-1 downto 0);
    signal acc_n   : signed(WA-1 downto 0);

begin
    -- un multiplicador: kp·e, ki·e y kd·de en tres ciclos seguidos
    ma <= (fase(2) ? de : e)(W+1 downto 0);
    mb <= (fase(0) ? signed(kp) : (fase(1) ? signed(ki) : signed(kd)));

    -- integración condicional: no integra si empujaría más allá del límite
    para <= aw and ((sat_alto and e(W)) or (sat_bajo and not(e(W))));
    suma  <= acc + prod;
    acc_n <= (para ? acc :
              (aw and (suma > L)) ? L :
              (aw and (suma < -L)) ? -L : suma);

    -- salida: suma de las tres partes, redondeo y saturación
    pt <= signed(prod(WA+1) & prod)(WA+1 downto 0);
    
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                e       <= to_signed(0, W+1);
                de      <= to_signed(0, W-1);
                med_ant <= to_signed(0, W-1);
                prod    <= to_signed(0, WP);
                pt      <= to_signed(0, WA+1);
                acc     <= to_signed(0, WA);
                dfil    <= to_signed(0, WP);
                u       <= to_signed(0, W-1);
                fase    <= (others => '0');
                sat     <= '0';
                sat_alto<= '0';
                sat_bajo<= '0';
                val     <= '0';
            else
                fase <= concat('0', en and (fase = "00000"));
                val  <= not(fase(4));
                if en = '1' and fase = "00000" then          -- ciclo 0: error y diferencia
                    e       <= cons - med;
                    de      <= med_ant - med;               -- derivada de −med
                    med_ant <= med;
                end if;
                if (fase(2 downto 0) /= "000") then         -- ciclos 1 a 3: productos
                    prod <= ma * mb;
                end if;
                if fase(1) = '1' then pt  <= prod;           -- kp·e
                end if;
                if fase(2) = '1' then acc <= acc_n;          -- + ki·e
                end if;
                if (fase(3) = '1') then                      -- filtro de kd·de
                    dfil <= dfil + ((prod - dfil) srl FD);
                end if;
                if fase(4) = '1' then                        -- ciclo 5: salida
                    if pt > UMAX then
                        u <= to_signed(UMAX, W-1);   sat_alto <= '1';  sat_bajo <= '0';
                    elsif pt < -UMAX then
                        u <= to_signed(-UMAX, W-1);  sat_alto <= '0';  sat_bajo <= '1';
                    else
                        u <= pt(W-1 downto 0);  sat_alto <= '0';  sat_bajo <= '0';
                    end if;
                    sat <= (pt > UMAX) or (pt < -UMAX);
                end if;
            end if;
        end if;
    end process;

end Behavioral;
