package bti.pds.dinner.store.domain;

import org.jspecify.annotations.NonNull;
import org.springframework.stereotype.Component;

import java.time.LocalTime;

@Component
public class BurgerCapacityPolicy extends StoreCapacityPolicy {

    @Override
    protected int calculateCurrentWorkload(int currentOrdersInProgress) {
        return currentOrdersInProgress;
    }

    @Override
    protected int calculateEffectiveCapacity(@NonNull Store store, @NonNull LocalTime currentTime) {
        return store.getMaxOrdersInProgress();
    }
}
