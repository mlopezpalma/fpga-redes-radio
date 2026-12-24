library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity pid is
    Generic (
        W : natural := 16; -- bits de cons, med y u
        C : natural := 18; -- bits de las ganancias
        F : natural := 12; -- bits fraccionarios de las ganancias
        FD : natural := 2;  -- filtro de la derivada: α = 2^-FD
        UMAX : positive := 1000;  -- límite de la salida
        WA : natural := 48     -- bits del integrador
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        en : in STD_LOGIC;          -- una muestra nueva
        aw : in STD_LOGIC;          -- antiwindup activo
        cons : in signed(W-1 downto 0);
        med : in signed(W-1 downto 0);
        kp : in signed(C-1 downto 0);
        ki : in signed(C-1 downto 0);
        kd : in signed(C-1 downto 0);
        u : out signed(W-1 downto 0);
        sat : out STD_LOGIC;         -- u está en el límite
        val : out STD_LOGIC          -- u nueva
    );
end pid;

architecture Behavioral of pid is

    constant WP : natural := W + 1 + C;
    constant L : signed(WA-1 downto 0) := to_signed(UMAX, WA);

begin

    process(clk)
        variable e, de, med_ant : signed(W-1 downto 0);
        variable prod, pt : signed(WP-1 downto 0);
        variable acc : signed(WA-1 downto 0);
        variable dfil : signed(WP-1 downto 0);
        variable sat_alto, sat_bajo : STD_LOGIC;
    begin
        if (rst = '1') then
            e <= (others => '0');
            de <= (others => '0');
            med_ant <= (others => '0');
            prod <= (others => '0');
            pt <= (others => '0');
            acc <= (others => '0');
            dfil <= (others => '0');
            u <= (others => '0');
            sat_alto <= '0';
            sat_bajo <= '0';
            val <= '0';

        elsif rising_edge(clk) then

            if (en = '1' and to_unsigned(5, 5) /= unsigned(fase)) then
                e <= cons - med;
                de <= med_ant - med;       -- derivada de −med
                med_ant <= med;

            elsif (fase > 0) then
            
                prod <= ma * mb;
            
                if (fase = 1) then
                    pt <= prod;
                elsif (fase = 2) then
                    acc <= acc_n;
                elsif (fase = 3) then
                    dfil <= dfil + ((prod - dfil) srl FD);
                end if;

            elsif (en = '1' and to_unsigned(5, 5) = unsigned(fase)) then
            
                if (vr > UMAX) then
                    u <= UMAX;   sat_alto <= '1';  sat_bajo <= '0';
                elsif (vr < -UMAX) then
                    u <= -UMAX;  sat_alto <= '0';  sat_bajo <= '1';
                else
                    u <= vr(W-1 downto 0);  sat_alto <= '0';  sat_bajo <= '0';
                end if;
            
                val <= '1';
                sat <= (vr > UMAX) or (vr < -UMAX);
            end if;

        end if;

    end process;

    ma := de when fase(2) = '1' else e;
    mb := kp when fase(0) = '1' else ki when fase(1) = '1' else kd;

end Behavioral;

signal vr : signed(WA+1 downto 0);
signal acc_n : signed(WA-1 downto 0);

begin

vr <= (pt + acc + dfil) srl F;
acc_n <= ((aw and (vr > L)) ? L :
         (aw and (vr < -L)) ? -L : vr + acc);

end Behavioral;
