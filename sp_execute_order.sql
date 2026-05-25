CREATE OR REPLACE PROCEDURE sp_execute_order(
    IN  p_order_id INTEGER,
    IN  p_user_id  INTEGER,
    OUT p_sale_id  INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_product_id INTEGER;
    v_quantity   INTEGER;
    v_status     VARCHAR(30);
    v_price      DECIMAL(12, 2);
    v_balance    INTEGER;
BEGIN
    SELECT o.product_id, o.order_quantity, o.order_status
      INTO v_product_id, v_quantity, v_status
      FROM "order" o
     WHERE o.order_id = p_order_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Заказ с id=% не найден', p_order_id;
    END IF;

    IF v_status IS DISTINCT FROM 'новый' THEN
        RAISE EXCEPTION 'Заказ % уже обработан (статус: %)', p_order_id, v_status;
    END IF;

    v_balance := fn_product_balance(v_product_id);
    IF v_balance < v_quantity THEN
        RAISE EXCEPTION 'Недостаточно товара на складе: остаток=%, требуется=%',
            v_balance, v_quantity;
    END IF;

    SELECT p.product_retail_price INTO v_price
      FROM product p WHERE p.product_id = v_product_id;

    IF v_price IS NULL THEN
        RAISE EXCEPTION 'Не задана розничная цена для товара id=%', v_product_id;
    END IF;

    INSERT INTO sale (order_id, product_id, user_id, sale_date, sale_quantity, sale_price)
    VALUES (p_order_id, v_product_id, p_user_id, CURRENT_DATE, v_quantity, v_price)
    RETURNING sale.sale_id INTO p_sale_id;

    UPDATE "order" o
       SET order_status = 'выполнен', sale_id = p_sale_id
     WHERE o.order_id = p_order_id;
END;
$$;
