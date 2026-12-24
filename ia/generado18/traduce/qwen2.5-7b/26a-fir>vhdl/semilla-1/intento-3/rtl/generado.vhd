library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fir_ts is
    generic (
        N         : natural := 41; 
        WX        : natural := 16; 
        WC        : natural := 18; 
        FRAC      : natural := 17; 
        WA        : natural := 34; 
        WO        : natural := 16; 
        SIMETRICO : boolean := true;
        COEF      : string  := "fir_coef.hex"
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        x     : in  signed(WX-1 downto 0);
        x_val : in  std_logic;
        y     : out signed(WO-1 downto 0);
        y_val : out std_logic
    );
end entity fir_ts;

architecture Behavioral of fir_ts is
    constant M  : natural := if SIMETRICO then (N + 1) / 2 else N; 
    constant WP : natural := WX + WC;
    signal c     : signed(WC-1 downto 0)(0 to N-1);
    file coef_file : text open read_mode is COEF;

    signal xr       : signed(WX-1 downto 0);
    signal p        : signed(WP-1 downto 0)(0 to M-1);
    signal s        : signed(WA-1 downto 0)(0 to N-1);
    signal v1, v2, v3 : std_logic;

begin
    -- Proceso para leer los coeficientes desde el archivo
    read_coef: process is
        variable line_data : line;
        variable c_value   : signed(WC-1 downto 0);
    begin
        while not endfile(coef_file) loop
            readline(coef_file, line_data);
            read(line_data, c_value);
            for i in 0 to N-1 loop
                if (i < M or SIMETRICO) then
                    c(i) <= c_value;
                else
                    c(N-i-1) <= c_value;
                end if;
            end loop;
        end loop;
    end process read_coef;

    -- Generación de los productos
    gen_mul: generate
        for k in 0 to M-1 generate
            p_gen: process (clk)
            begin
                if rising_edge(clk) then
                    if rst = '1' then
                        p(k*WP+k+1 downto k) <= (others => '0');
                    elsif v2 = '1' then
                        p(k*WP+k+1 downto k) <= std_logic_vector(xr * c(k));
                    end if;
                end if;
            end process p_gen;
        end generate gen_mul;

    -- Generación de las sumas parciales
    gen_suma: generate
        for k in 0 to N-1 generate
            localparam J = (k < M) ? k : N - 1 - k;   -- producto compartido
            signal sig : signed(WA-1 downto 0);
        begin
            if k = N - 1 then
                assign_gen: process (clk)
                begin
                    if rising_edge(clk) then
                        s(k*WA+k+1 downto k) <= (others => '0');
                    end if;
                end process assign_gen;
            else
                sig_gen: process (clk)
                begin
                    if rising_edge(clk) then
                        if rst = '1' then
                            s(k*WA+k+1 downto k) <= (others => '0');
                        elsif v2 = '1' then
                            s(k*WA+k+1 downto k) <= std_logic_vector(signed(p(J*WP+J+1 downto J)) + signed(p(k*WP+k+1 downto k)));
                        end if;
                    end if;
                end process sig_gen;
            end if;
        end generate gen_suma;

    -- Etapa 4: redondeo al más cercano y saturación a WO bits
    s0 : signal is signed(s(0 to WA-1));
    rnd : constant signed(WA+1 downto 0) := (others => '0') + 2**(FRAC-1);
    r : signal is resize(s0 + rnd, WA+1);

    y_gen: process (clk)
    begin
        if rising_edge(clk) then
            xr <= x;
            v1 <= x_val;
            v2 <= v1 and v3;
            v3 <= v2;
            if v3 = '1' then
                y <= resize(std_logic_vector(r(0 to WO-1)), WO);
            end if;
        end if;
    end process y_gen;

end architecture Behavioral;
