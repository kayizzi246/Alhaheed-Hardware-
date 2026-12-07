import Shell from '@/components/Shell';

export default function CashierLayout({ children }) {
  return <Shell allow={['cashier', 'accounts', 'manager']}>{children}</Shell>;
}
