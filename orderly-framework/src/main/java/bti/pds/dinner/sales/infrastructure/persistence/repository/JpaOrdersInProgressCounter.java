package bti.pds.dinner.sales.infrastructure.persistence.repository;

import java.util.List;
import bti.pds.dinner.sales.domain.SaleStatus;
import bti.pds.dinner.store.domain.OrdersInProgressCounter;
import org.springframework.stereotype.Repository;

@Repository
public class JpaOrdersInProgressCounter implements OrdersInProgressCounter {

    private final SaleEntityRepository saleRepository;

    public JpaOrdersInProgressCounter(SaleEntityRepository saleRepository) {
        this.saleRepository = saleRepository;
    }

    @Override
    public int countOrdersInProgress() {
        return Math.toIntExact(saleRepository.countByStatusIn(List.of(SaleStatus.PENDENTE, SaleStatus.EM_PREPARO)));
    }
}
