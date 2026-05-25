CREATE OR REPLACE FUNCTION trg_fn_order_status_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.order_status = 'выполнен'
       AND NEW.order_status IS DISTINCT FROM 'выполнен' THEN
        RAISE EXCEPTION 'Нельзя изменить статус выполненного заказа %', OLD.order_id;
    END IF;

    IF NEW.order_status NOT IN ('новый', 'выполнен', 'отклонён') THEN
        RAISE EXCEPTION 'Недопустимый статус заказа: %', NEW.order_status;
    END IF;

    IF NEW.order_status = 'выполнен' AND NEW.sale_id IS NULL THEN
        RAISE EXCEPTION 'Для статуса «выполнен» необходимо указать sale_id';
    END IF;

    IF NEW.order_status = 'отклонён' AND NEW.sale_id IS NOT NULL THEN
        RAISE EXCEPTION 'Отклонённый заказ не должен иметь sale_id';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_order_status_guard
    BEFORE UPDATE OF order_status, sale_id
    ON "order"
    FOR EACH ROW
    EXECUTE PROCEDURE trg_fn_order_status_guard();
