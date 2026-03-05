--
-- PostgreSQL database dump
--

\restrict wY9fo15XcCeas18Wav8aXSvDFMZaQzwlirHSV4bUP53gpsS3aoUsuWRlDFW3Pjw

-- Dumped from database version 18.1
-- Dumped by pg_dump version 18.1

-- Started on 2026-03-04 23:54:59

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 884 (class 1247 OID 16436)
-- Name: sex_type; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.sex_type AS ENUM (
    'M',
    'F'
);


ALTER TYPE public.sex_type OWNER TO postgres;

--
-- TOC entry 242 (class 1255 OID 32768)
-- Name: calculate_order_total(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.calculate_order_total(p_order_id integer) RETURNS numeric
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_total NUMERIC := 0;
BEGIN
    SELECT SUM(
        (i.price * si.quantity - si.discount) 
        + CASE 
            WHEN si.taxable THEN (i.price * si.quantity - si.discount) * si.sales_tax_rate
            ELSE 0
          END
    )
    INTO v_total
    FROM sales_item si
    JOIN item i ON si.item_id = i.id
    WHERE si.sales_order_id = p_order_id;

    RETURN COALESCE(v_total, 0);
END;
$$;


ALTER FUNCTION public.calculate_order_total(p_order_id integer) OWNER TO postgres;

--
-- TOC entry 247 (class 1255 OID 24638)
-- Name: fn_check_month_orders(integer, integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_check_month_orders(the_month integer, the_year integer) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
declare total_orders int;
begin
	select count(purchase_order_number) into total_orders
	from sales_order
	where extract(month from time_order_taken) = the_month
	and extract(year from time_order_taken) = the_year;
	if total_orders > 2 then
		return concat(total_orders, ' orders : doing good');
	elseif total_orders < 2 then
		return concat(total_orders, ' orders : doing bad');
	else
		return concat(total_orders, ' orders : on target');	
	end if;	
end;
$$;


ALTER FUNCTION public.fn_check_month_orders(the_month integer, the_year integer) OWNER TO postgres;

--
-- TOC entry 256 (class 1255 OID 24645)
-- Name: fn_customer_by_state(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_customer_by_state(c_state character varying) RETURNS text
    LANGUAGE plpgsql
    AS $$
declare
	cust_names text default '';
	rec_customer record;
	cur_cust_by_state cursor(c_state varchar)
	for
		select first_name, last_name, state
		from customer
		where state = c_state;
	begin
		open cur_cust_by_state(c_state);
		loop
			fetch cur_cust_by_state into rec_customer;
			exit when not found;
			cust_names:= cust_names || rec_customer.first_name || '' || rec_customer.last_name || ', ';
		end loop;
		close cur_cust_by_state;
		return cust_names;
	end;
$$;


ALTER FUNCTION public.fn_customer_by_state(c_state character varying) OWNER TO postgres;

--
-- TOC entry 240 (class 1255 OID 24630)
-- Name: fn_get_customer_birthday(integer, character varying, character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_get_customer_birthday(month_or_year integer, OUT bd_month integer, OUT bd_day integer, f_name character varying, l_name character varying) RETURNS record
    LANGUAGE plpgsql
    AS $$
begin
	select extract(month from birth_date), extract(day from birth_date), first_name, last_name
	into bd_month, bd_day, f_name, l_name
	from customer
	where extract(month from birth_date) = month_or_year
	or extract(year from birth_date) = month_or_year
	limit 1;
end;
$$;


ALTER FUNCTION public.fn_get_customer_birthday(month_or_year integer, OUT bd_month integer, OUT bd_day integer, f_name character varying, l_name character varying) OWNER TO postgres;

--
-- TOC entry 238 (class 1255 OID 24623)
-- Name: fn_get_price_product_name(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_get_price_product_name(product_name character varying) RETURNS numeric
    LANGUAGE plpgsql
    AS $$
begin
	return item.price
	from item
	natural join product
	where product.name = product_name;
end
$$;


ALTER FUNCTION public.fn_get_price_product_name(product_name character varying) OWNER TO postgres;

--
-- TOC entry 255 (class 1255 OID 24640)
-- Name: fn_get_supplier_value(character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_get_supplier_value(the_supplier character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $_$
declare supplier_name varchar;
		price_sum numeric;
begin
	select product.supplier, sum(item.price)
	into supplier_name, price_sum
	from product, item
	where product.supplier = the_supplier
	group by product.supplier;
	return concat(supplier_name, ' Inventory value : $', price_sum);
end;
$_$;


ALTER FUNCTION public.fn_get_supplier_value(the_supplier character varying) OWNER TO postgres;

--
-- TOC entry 241 (class 1255 OID 24633)
-- Name: fn_get_top10_expensive_products(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_get_top10_expensive_products() RETURNS TABLE(name character varying, supplier character varying, price numeric)
    LANGUAGE plpgsql
    AS $$
begin
	return query
	select product.name, product.supplier, item.price
	from item
	natural join product
	order by item.price desc
	limit 10;
end;
$$;


ALTER FUNCTION public.fn_get_top10_expensive_products() OWNER TO postgres;

--
-- TOC entry 239 (class 1255 OID 24628)
-- Name: fn_random_salesperson(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_random_salesperson() RETURNS character varying
    LANGUAGE plpgsql
    AS $$
declare rand int; emp record;
begin
	select random()*(25 - 1) + 1 into rand;
	select * from sales_person into emp
	where id = rand;
	return concat(emp.first_name, ' ', emp.last_name);
end;
$$;


ALTER FUNCTION public.fn_random_salesperson() OWNER TO postgres;

--
-- TOC entry 257 (class 1255 OID 32769)
-- Name: get_salesperson_performance(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.get_salesperson_performance(p_year integer) RETURNS TABLE(sales_person_id integer, full_name character varying, total_sales numeric, total_orders integer, average_order_value numeric)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        sp.id AS sales_person_id,
        (sp.first_name || ' ' || sp.last_name)::VARCHAR AS full_name,
        -- Calculate total sales accurately
        SUM(order_totals.order_sum) AS total_sales,
        COUNT(order_totals.order_id)::INT AS total_orders,
        CASE 
            WHEN COUNT(order_totals.order_id) > 0 
            THEN SUM(order_totals.order_sum) / COUNT(order_totals.order_id)
            ELSE 0 
        END AS average_order_value
    FROM sales_person sp
    JOIN (
        -- Subquery to calculate total per order first
        SELECT 
            so.sales_person_id,
            so.id AS order_id,
            SUM(si.quantity * i.price * (1 - si.discount/100) * (1 + si.sales_tax_rate/100)) AS order_sum
        FROM sales_order so
        JOIN sales_item si ON si.sales_order_id = so.id
        JOIN item i ON i.id = si.item_id
        WHERE EXTRACT(YEAR FROM so.time_order_taken) = p_year
        GROUP BY so.sales_person_id, so.id
    ) AS order_totals ON order_totals.sales_person_id = sp.id
    GROUP BY sp.id, sp.first_name, sp.last_name
    ORDER BY total_sales DESC;
END;
$$;


ALTER FUNCTION public.get_salesperson_performance(p_year integer) OWNER TO postgres;

--
-- TOC entry 258 (class 1255 OID 40961)
-- Name: recalc_order_total(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.recalc_order_total() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_id INT;
BEGIN
    -- Determine which order is affected
    IF TG_OP = 'DELETE' THEN
        v_order_id := OLD.sales_order_id;
    ELSE
        v_order_id := NEW.sales_order_id;
    END IF;

    -- Recalculate total
    UPDATE sales_order so
    SET total_amount = COALESCE((
        SELECT SUM(
            (i.price * si.quantity)                     -- base price
            - (i.price * si.quantity * si.discount)     -- discount
            + (
                CASE 
                    WHEN si.taxable = TRUE 
                    THEN (i.price * si.quantity * si.sales_tax_rate)
                    ELSE 0
                END
              )                                          -- tax
        )
        FROM sales_item si
        JOIN item i ON i.id = si.item_id
        WHERE si.sales_order_id = v_order_id
    ), 0)
    WHERE so.id = v_order_id;

    RETURN NULL;
END;
$$;


ALTER FUNCTION public.recalc_order_total() OWNER TO postgres;

--
-- TOC entry 259 (class 1255 OID 40964)
-- Name: validate_sales_item(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.validate_sales_item() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check quantity
    IF NEW.quantity <= 0 THEN
        RAISE EXCEPTION 'Quantity must be greater than 0';
    END IF;

    -- Check discount
    IF NEW.discount < 0 OR NEW.discount > 0.5 THEN
        RAISE EXCEPTION 'Discount must be between 0 and 0.5 (0%% - 50%%)';
    END IF;

    -- Check tax rate
    IF NEW.sales_tax_rate < 0 OR NEW.sales_tax_rate > 0.2 THEN
        RAISE EXCEPTION 'Sales tax rate must be between 0 and 0.2 (0%% - 20%%)';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION public.validate_sales_item() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 235 (class 1259 OID 24581)
-- Name: country; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.country (
    country character varying(255) CONSTRAINT state_country_state_not_null NOT NULL,
    states text[]
);


ALTER TABLE public.country OWNER TO postgres;

--
-- TOC entry 220 (class 1259 OID 16416)
-- Name: customer; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.customer (
    first_name character varying(30) NOT NULL,
    last_name character varying(30) NOT NULL,
    email character varying(30) NOT NULL,
    company character varying(60) NOT NULL,
    street character varying(60) NOT NULL,
    city character varying(50) NOT NULL,
    state character(40) NOT NULL,
    zip integer NOT NULL,
    phone character varying(20) NOT NULL,
    birth_date date NOT NULL,
    sex public.sex_type NOT NULL,
    date_entered timestamp without time zone NOT NULL,
    id integer NOT NULL,
    country character varying(255)
);


ALTER TABLE public.customer OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 16415)
-- Name: customer_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.customer_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.customer_id_seq OWNER TO postgres;

--
-- TOC entry 5064 (class 0 OID 0)
-- Dependencies: 219
-- Name: customer_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.customer_id_seq OWNED BY public.customer.id;


--
-- TOC entry 228 (class 1259 OID 16495)
-- Name: item; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.item (
    product_id integer,
    size integer NOT NULL,
    color character varying(30) NOT NULL,
    picture character varying(256) NOT NULL,
    price numeric(6,2) NOT NULL,
    id integer NOT NULL
);


ALTER TABLE public.item OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 16494)
-- Name: item_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.item_id_seq OWNER TO postgres;

--
-- TOC entry 5065 (class 0 OID 0)
-- Dependencies: 227
-- Name: item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.item_id_seq OWNED BY public.item.id;


--
-- TOC entry 232 (class 1259 OID 16537)
-- Name: sales_item; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sales_item (
    item_id integer,
    sales_order_id integer,
    quantity integer NOT NULL,
    discount numeric(3,2) DEFAULT 0,
    taxable boolean DEFAULT false NOT NULL,
    sales_tax_rate numeric(5,2) DEFAULT 0 NOT NULL,
    id integer NOT NULL
);


ALTER TABLE public.sales_item OWNER TO postgres;

--
-- TOC entry 230 (class 1259 OID 16512)
-- Name: sales_order; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sales_order (
    customer_id integer,
    sales_person_id integer,
    time_order_taken timestamp without time zone NOT NULL,
    purchase_order_number bigint NOT NULL,
    credit_card_number character varying(16) NOT NULL,
    credit_card_exper_month smallint NOT NULL,
    credit_card_exper_day smallint NOT NULL,
    credit_card_secret_code smallint NOT NULL,
    name_on_card character varying(100) NOT NULL,
    id integer NOT NULL,
    total_amount numeric(12,2) DEFAULT 0
);


ALTER TABLE public.sales_order OWNER TO postgres;

--
-- TOC entry 237 (class 1259 OID 40965)
-- Name: mv_monthly_sales; Type: MATERIALIZED VIEW; Schema: public; Owner: postgres
--

CREATE MATERIALIZED VIEW public.mv_monthly_sales AS
 SELECT EXTRACT(year FROM so.time_order_taken) AS year,
    EXTRACT(month FROM so.time_order_taken) AS month,
    count(DISTINCT so.id) AS total_orders,
    COALESCE(sum(si.quantity), (0)::bigint) AS total_items_sold,
    COALESCE(sum(so.total_amount), (0)::numeric) AS total_revenue,
        CASE
            WHEN (count(DISTINCT so.id) > 0) THEN round((sum(so.total_amount) / (count(DISTINCT so.id))::numeric), 2)
            ELSE (0)::numeric
        END AS avg_order_value
   FROM (public.sales_order so
     LEFT JOIN public.sales_item si ON ((si.sales_order_id = so.id)))
  GROUP BY (EXTRACT(year FROM so.time_order_taken)), (EXTRACT(month FROM so.time_order_taken))
  ORDER BY (EXTRACT(year FROM so.time_order_taken)), (EXTRACT(month FROM so.time_order_taken))
  WITH NO DATA;


ALTER MATERIALIZED VIEW public.mv_monthly_sales OWNER TO postgres;

--
-- TOC entry 226 (class 1259 OID 16477)
-- Name: product; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.product (
    type_id integer,
    name character varying(30) NOT NULL,
    supplier character varying(30) NOT NULL,
    description text NOT NULL,
    id integer NOT NULL
);


ALTER TABLE public.product OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 16476)
-- Name: product_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_id_seq OWNER TO postgres;

--
-- TOC entry 5066 (class 0 OID 0)
-- Dependencies: 225
-- Name: product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.product_id_seq OWNED BY public.product.id;


--
-- TOC entry 224 (class 1259 OID 16468)
-- Name: product_type; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.product_type (
    name character varying(30) NOT NULL,
    id integer NOT NULL
);


ALTER TABLE public.product_type OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 16467)
-- Name: product_type_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.product_type_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_type_id_seq OWNER TO postgres;

--
-- TOC entry 5067 (class 0 OID 0)
-- Dependencies: 223
-- Name: product_type_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.product_type_id_seq OWNED BY public.product_type.id;


--
-- TOC entry 222 (class 1259 OID 16447)
-- Name: sales_person; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sales_person (
    first_name character varying(30) NOT NULL,
    last_name character varying(30) NOT NULL,
    email character varying(30) NOT NULL,
    company character varying(60) NOT NULL,
    street character varying(60) NOT NULL,
    city character varying(50) NOT NULL,
    state character(40) DEFAULT 'PA'::bpchar NOT NULL,
    zip integer NOT NULL,
    phone character varying(20) NOT NULL,
    birth_date date NOT NULL,
    sex character(1) NOT NULL,
    date_hired timestamp without time zone NOT NULL,
    id integer NOT NULL,
    country character varying(256)
);


ALTER TABLE public.sales_person OWNER TO postgres;

--
-- TOC entry 236 (class 1259 OID 24618)
-- Name: purchase_order_view; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.purchase_order_view AS
 SELECT sales_order.purchase_order_number,
    customer.company,
    sales_item.quantity,
    product.supplier,
    product.name,
    item.price,
    ((sales_item.quantity)::numeric * item.price) AS total,
    concat(sales_person.first_name, '', sales_person.last_name) AS salesperson
   FROM (((((public.sales_item
     JOIN public.sales_order ON ((sales_order.id = sales_item.sales_order_id)))
     JOIN public.item ON ((item.id = sales_item.item_id)))
     JOIN public.customer ON ((sales_order.customer_id = sales_order.customer_id)))
     JOIN public.product ON ((product.id = item.product_id)))
     JOIN public.sales_person ON ((sales_person.id = sales_order.sales_person_id)))
  ORDER BY sales_order.purchase_order_number;


ALTER VIEW public.purchase_order_view OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 16536)
-- Name: sales_item_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sales_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sales_item_id_seq OWNER TO postgres;

--
-- TOC entry 5068 (class 0 OID 0)
-- Dependencies: 231
-- Name: sales_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sales_item_id_seq OWNED BY public.sales_item.id;


--
-- TOC entry 229 (class 1259 OID 16511)
-- Name: sales_order_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sales_order_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sales_order_id_seq OWNER TO postgres;

--
-- TOC entry 5069 (class 0 OID 0)
-- Dependencies: 229
-- Name: sales_order_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sales_order_id_seq OWNED BY public.sales_order.id;


--
-- TOC entry 221 (class 1259 OID 16446)
-- Name: sales_person_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sales_person_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sales_person_id_seq OWNER TO postgres;

--
-- TOC entry 5070 (class 0 OID 0)
-- Dependencies: 221
-- Name: sales_person_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sales_person_id_seq OWNED BY public.sales_person.id;


--
-- TOC entry 234 (class 1259 OID 16561)
-- Name: transaction; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transaction (
    name character varying(30) CONSTRAINT transaction_type_name_not_null NOT NULL,
    payment_type character varying(30) CONSTRAINT transaction_type_payment_type_not_null NOT NULL,
    id integer CONSTRAINT transaction_type_id_not_null NOT NULL
);


ALTER TABLE public.transaction OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 16560)
-- Name: transaction_type_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.transaction_type_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.transaction_type_id_seq OWNER TO postgres;

--
-- TOC entry 5071 (class 0 OID 0)
-- Dependencies: 233
-- Name: transaction_type_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.transaction_type_id_seq OWNED BY public.transaction.id;


--
-- TOC entry 4871 (class 2604 OID 16419)
-- Name: customer id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.customer ALTER COLUMN id SET DEFAULT nextval('public.customer_id_seq'::regclass);


--
-- TOC entry 4876 (class 2604 OID 16498)
-- Name: item id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.item ALTER COLUMN id SET DEFAULT nextval('public.item_id_seq'::regclass);


--
-- TOC entry 4875 (class 2604 OID 16480)
-- Name: product id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product ALTER COLUMN id SET DEFAULT nextval('public.product_id_seq'::regclass);


--
-- TOC entry 4874 (class 2604 OID 16471)
-- Name: product_type id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product_type ALTER COLUMN id SET DEFAULT nextval('public.product_type_id_seq'::regclass);


--
-- TOC entry 4882 (class 2604 OID 16543)
-- Name: sales_item id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_item ALTER COLUMN id SET DEFAULT nextval('public.sales_item_id_seq'::regclass);


--
-- TOC entry 4877 (class 2604 OID 16515)
-- Name: sales_order id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_order ALTER COLUMN id SET DEFAULT nextval('public.sales_order_id_seq'::regclass);


--
-- TOC entry 4873 (class 2604 OID 16451)
-- Name: sales_person id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_person ALTER COLUMN id SET DEFAULT nextval('public.sales_person_id_seq'::regclass);


--
-- TOC entry 4883 (class 2604 OID 16564)
-- Name: transaction id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transaction ALTER COLUMN id SET DEFAULT nextval('public.transaction_type_id_seq'::regclass);


--
-- TOC entry 4885 (class 2606 OID 16434)
-- Name: customer customer_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.customer
    ADD CONSTRAINT customer_pkey PRIMARY KEY (id);


--
-- TOC entry 4893 (class 2606 OID 16505)
-- Name: item item_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.item
    ADD CONSTRAINT item_pkey PRIMARY KEY (id);


--
-- TOC entry 4891 (class 2606 OID 16488)
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (id);


--
-- TOC entry 4889 (class 2606 OID 16475)
-- Name: product_type product_type_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product_type
    ADD CONSTRAINT product_type_pkey PRIMARY KEY (id);


--
-- TOC entry 4897 (class 2606 OID 16549)
-- Name: sales_item sales_item_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_item
    ADD CONSTRAINT sales_item_pkey PRIMARY KEY (id);


--
-- TOC entry 4895 (class 2606 OID 16525)
-- Name: sales_order sales_order_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_order
    ADD CONSTRAINT sales_order_pkey PRIMARY KEY (id);


--
-- TOC entry 4887 (class 2606 OID 16466)
-- Name: sales_person sales_person_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_person
    ADD CONSTRAINT sales_person_pkey PRIMARY KEY (id);


--
-- TOC entry 4902 (class 2606 OID 24588)
-- Name: country state_country_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.country
    ADD CONSTRAINT state_country_pkey PRIMARY KEY (country);


--
-- TOC entry 4900 (class 2606 OID 16569)
-- Name: transaction transaction_type_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transaction
    ADD CONSTRAINT transaction_type_pkey PRIMARY KEY (id);


--
-- TOC entry 4898 (class 1259 OID 16570)
-- Name: transaction_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX transaction_id ON public.transaction USING btree (name);


--
-- TOC entry 4909 (class 2620 OID 40962)
-- Name: sales_item trg_recalc_order_total; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_recalc_order_total AFTER INSERT OR DELETE OR UPDATE ON public.sales_item FOR EACH ROW EXECUTE FUNCTION public.recalc_order_total();


--
-- TOC entry 4904 (class 2606 OID 16506)
-- Name: item item_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.item
    ADD CONSTRAINT item_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- TOC entry 4903 (class 2606 OID 16489)
-- Name: product product_type_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_type_id_fkey FOREIGN KEY (type_id) REFERENCES public.product_type(id);


--
-- TOC entry 4907 (class 2606 OID 16550)
-- Name: sales_item sales_item_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_item
    ADD CONSTRAINT sales_item_item_id_fkey FOREIGN KEY (item_id) REFERENCES public.item(id);


--
-- TOC entry 4908 (class 2606 OID 16555)
-- Name: sales_item sales_item_sales_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_item
    ADD CONSTRAINT sales_item_sales_order_id_fkey FOREIGN KEY (sales_order_id) REFERENCES public.sales_order(id);


--
-- TOC entry 4905 (class 2606 OID 16526)
-- Name: sales_order sales_order_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_order
    ADD CONSTRAINT sales_order_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customer(id);


--
-- TOC entry 4906 (class 2606 OID 16531)
-- Name: sales_order sales_order_sales_person_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sales_order
    ADD CONSTRAINT sales_order_sales_person_id_fkey FOREIGN KEY (sales_person_id) REFERENCES public.sales_person(id);


-- Completed on 2026-03-04 23:54:59

--
-- PostgreSQL database dump complete
--

\unrestrict wY9fo15XcCeas18Wav8aXSvDFMZaQzwlirHSV4bUP53gpsS3aoUsuWRlDFW3Pjw

