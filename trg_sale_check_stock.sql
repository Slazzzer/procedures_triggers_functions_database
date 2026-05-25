CREATE OR REPLACE FUNCTION trg_fn_sale_check_stock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_balance INTEGER;
    v_exclude INTEGER;
BEGIN
    IF NEW.sale_quantity IS NULL OR NEW.sale_quantity <= 0 THEN
        RAISE EXCEPTION 'Количество продажи должно быть положительным';
    END IF;

    v_exclude := CASE WHEN TG_OP = 'UPDATE' THEN OLD.sale_id ELSE NULL END;
    v_balance := fn_product_balance(NEW.product_id, v_exclude);

    IF v_balance < NEW.sale_quantity THEN
        RAISE EXCEPTION 'Продажа отклонена: остаток=%, запрошено=%',
            v_balance, NEW.sale_quantity;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_sale_check_stock
    BEFORE INSERT OR UPDATE OF product_id, sale_quantity
    ON sale
    FOR EACH ROW
    EXECUTE PROCEDURE trg_fn_sale_check_stock();
