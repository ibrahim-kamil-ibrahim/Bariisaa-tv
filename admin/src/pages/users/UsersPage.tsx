import { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  Box,
  Chip,
  IconButton,
  Tooltip,
  Typography,
  Card,
  CardContent,
  CardActions,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Button,
  TextField,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  Grid,
  Alert,
  Avatar,
  Divider,
  Tabs,
  Tab,
  Checkbox,
  InputAdornment,
  ToggleButton,
  ToggleButtonGroup,
  Paper,
  Skeleton,
} from '@mui/material';
import {
  Delete as DeleteIcon,
  RefreshCw as RefreshIcon,
  LockOpen as ResetIcon,
  Search as SearchIcon,
  UserCog as UserCogIcon,
  Users as UsersIcon,
  UserCheck as UserCheckIcon,
  Crown as CrownIcon,
  User as UserIcon,
  ChevronLeft as ChevronLeftIcon,
  ChevronRight as ChevronRightIcon,
  X as ClearIcon,
} from 'lucide-react';
import PageHeader from '../../components/PageHeader';
import FadeIn from '../../components/FadeIn';
import EmptyState from '../../components/EmptyState';
import StatCard from '../../components/StatCard';
import StatusChip from '../../components/StatusChip';
import AssignRolesDialog, { AssignRolesTarget } from '../../components/AssignRolesDialog';
import api from '../../services/api';
import { useNotificationStore } from '../../store/notificationStore';
import { palette } from '../../theme';

interface UserSubscription {
  id: string;
  status: string;
  startDate: string;
  endDate: string;
  plan?: { id: string; name: string };
}

interface User {
  id: string;
  name: string;
  email: string;
  phone?: string | null;
  status: string;
  role?: string;
  roles?: { role: { id: string; name: string } }[];
  avatar?: string;
  avatarUrl?: string | null;
  lastLogin?: string;
  createdAt: string;
  _count?: { devices?: number; subscriptions?: number };
  subscriptions?: UserSubscription[];
}

interface UsersMeta {
  page?: number;
  limit?: number;
  total?: number;
  totalPages?: number;
  counts?: { total: number; active: number; paid: number; free: number };
}

const STATUS_TABS = ['', 'ACTIVE', 'SUSPENDED', 'BLOCKED'];
const STATUS_TAB_LABELS = ['All users', 'Active', 'Suspended', 'Blocked'];
const ACCESS_TABS: ('' | 'paid' | 'free')[] = ['', 'paid', 'free'];

function activeSubscription(user: User): UserSubscription | undefined {
  const now = Date.now();
  return (user.subscriptions || []).find(
    (s) => s.status === 'ACTIVE' && new Date(s.endDate).getTime() > now
  );
}

function roleNames(user: User): string[] {
  if (user.roles?.length) return user.roles.map((ur) => ur.role.name);
  return user.role ? [user.role] : [];
}

function formatDate(value?: string | null) {
  if (!value) return '—';
  return new Date(value).toLocaleDateString('en-US', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
  });
}

export default function UsersPage() {
  const queryClient = useQueryClient();
  const addNotification = useNotificationStore((s) => s.addNotification);

  const [page, setPage] = useState(0);
  const [limit, setLimit] = useState(20);
  const [search, setSearch] = useState('');
  const [sortBy, setSortBy] = useState('createdAt');
  const [sortOrder, setSortOrder] = useState<'asc' | 'desc'>('desc');
  const [statusDialog, setStatusDialog] = useState<{ id: string; status: string } | null>(null);
  const [statusValue, setStatusValue] = useState('');
  const [resetDialog, setResetDialog] = useState<string | null>(null);
  const [newPassword, setNewPassword] = useState('');
  const [deleteDialog, setDeleteDialog] = useState<{ id: string; name: string } | null>(null);
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [bulkStatusDialog, setBulkStatusDialog] = useState(false);
  const [bulkStatusValue, setBulkStatusValue] = useState('SUSPENDED');
  const [bulkDeleteDialog, setBulkDeleteDialog] = useState(false);
  const [tab, setTab] = useState(0);
  const [statusFilter, setStatusFilter] = useState('');
  const [accessFilter, setAccessFilter] = useState<'' | 'paid' | 'free'>('');
  const [rolesTarget, setRolesTarget] = useState<AssignRolesTarget | null>(null);

  const { data, isLoading, isFetching, isError, error, refetch } = useQuery({
    queryKey: ['users', page, limit, search, statusFilter, accessFilter, sortBy, sortOrder],
    queryFn: () =>
      api
        .get('/users', {
          params: {
            page: page + 1,
            limit,
            search: search || undefined,
            status: statusFilter || undefined,
            access: accessFilter || undefined,
            sortBy,
            sortOrder,
          },
        })
        .then((r) => r.data),
  });

  const statusMutation = useMutation({
    mutationFn: ({ id, status }: { id: string; status: string }) => api.patch(`/users/${id}/status`, { status, reason: 'Admin update' }),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['users'] }); setStatusDialog(null); addNotification('Status updated', 'success'); },
    onError: (err: any) => addNotification(err?.response?.data?.message || 'Failed to update status', 'error'),
  });

  const resetMutation = useMutation({
    mutationFn: ({ id, password }: { id: string; password: string }) => api.post(`/users/${id}/reset-password`, { newPassword: password }),
    onSuccess: () => { setResetDialog(null); setNewPassword(''); addNotification('Password reset', 'success'); },
    onError: (err: any) => addNotification(err?.response?.data?.message || 'Failed to reset password', 'error'),
  });

  const deleteMutation = useMutation({
    mutationFn: (id: string) => api.delete(`/users/${id}`),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['users'] }); setDeleteDialog(null); addNotification('User deleted', 'success'); },
    onError: (err: any) => addNotification(err?.response?.data?.message || 'Failed to delete user', 'error'),
  });

  const bulkStatusMutation = useMutation({
    mutationFn: ({ ids, status }: { ids: string[]; status: string }) => api.post('/users/bulk-status', { ids, status }),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['users'] }); setSelectedIds([]); setBulkStatusDialog(false); addNotification('Bulk status updated', 'success'); },
    onError: (err: any) => addNotification(err?.response?.data?.message || 'Failed', 'error'),
  });

  const bulkDeleteMutation = useMutation({
    mutationFn: (ids: string[]) => api.post('/users/bulk-delete', { ids }),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['users'] }); setSelectedIds([]); setBulkDeleteDialog(false); addNotification('Users deleted', 'success'); },
    onError: (err: any) => addNotification(err?.response?.data?.message || 'Failed', 'error'),
  });

  const users: User[] = data?.data || [];
  const meta = (data?.meta || {}) as UsersMeta;
  const counts = meta.counts || { total: 0, active: 0, paid: 0, free: 0 };
  const totalFiltered = meta.total || 0;
  const totalPages = meta.totalPages || 1;
  const rangeStart = totalFiltered === 0 ? 0 : page * limit + 1;
  const rangeEnd = Math.min((page + 1) * limit, totalFiltered);
  const hasFilters = !!search || !!statusFilter || !!accessFilter;

  const toggleSelected = (id: string) => {
    setSelectedIds((prev) => (prev.includes(id) ? prev.filter((i) => i !== id) : [...prev, id]));
  };

  const clearFilters = () => {
    setSearch('');
    setStatusFilter('');
    setTab(0);
    setAccessFilter('');
    setPage(0);
  };

  return (
    <FadeIn>
      <Box>
        <PageHeader
          title="Users"
          subtitle={`${counts.total.toLocaleString()} registered · ${counts.paid.toLocaleString()} paid · ${counts.free.toLocaleString()} free`}
          actionLabel={isFetching ? 'Refreshing…' : 'Refresh'}
          actionIcon={<RefreshIcon size={18} />}
          onAction={() => refetch()}
        />

        {isError && (
          <Alert severity="error" sx={{ mb: 2.5 }}>
            {(error as any)?.response?.data?.message || (error as any)?.message || 'Failed to load users'}
          </Alert>
        )}

        {/* Summary cards */}
        <Grid container spacing={2} sx={{ mb: 3 }}>
          <Grid item xs={6} md={3}>
            <StatCard icon={<UsersIcon size={20} />} label="Total users" value={counts.total} />
          </Grid>
          <Grid item xs={6} md={3}>
            <StatCard
              icon={<UserCheckIcon size={20} />}
              label="Active"
              value={counts.active}
              bgColor={palette.emeraldLight}
              iconColor={palette.emerald}
            />
          </Grid>
          <Grid item xs={6} md={3}>
            <StatCard
              icon={<CrownIcon size={20} />}
              label="Paid users"
              value={counts.paid}
              bgColor={palette.goldLight}
              iconColor={palette.goldDark}
            />
          </Grid>
          <Grid item xs={6} md={3}>
            <StatCard
              icon={<UserIcon size={20} />}
              label="Free users"
              value={counts.free}
              bgColor={palette.warmGrayLight}
              iconColor={palette.inkMuted}
            />
          </Grid>
        </Grid>

        {/* Filter / toolbar */}
        <Paper
          elevation={0}
          sx={{
            mb: 2.5,
            borderRadius: 3,
            border: `1px solid ${palette.warmGrayLight}`,
            overflow: 'hidden',
          }}
        >
          <Tabs
            value={tab}
            onChange={(_, v) => { setTab(v); setStatusFilter(STATUS_TABS[v]); setPage(0); }}
            variant="scrollable"
            scrollButtons="auto"
            sx={{
              minHeight: 44,
              px: 1,
              borderBottom: `1px solid ${palette.warmGrayLight}`,
              '& .MuiTab-root': { minHeight: 44, py: 0, fontWeight: 600, textTransform: 'none', fontSize: 13.5 },
            }}
          >
            {STATUS_TAB_LABELS.map((label) => (
              <Tab key={label} label={label} />
            ))}
          </Tabs>

          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, flexWrap: 'wrap', p: 1.5 }}>
            <TextField
              size="small"
              placeholder="Search by name, email or phone…"
              value={search}
              onChange={(e) => { setSearch(e.target.value); setPage(0); }}
              sx={{ flex: '1 1 260px', maxWidth: 420 }}
              InputProps={{
                startAdornment: (
                  <InputAdornment position="start">
                    <SearchIcon size={16} />
                  </InputAdornment>
                ),
                endAdornment: search ? (
                  <InputAdornment position="end">
                    <IconButton size="small" onClick={() => { setSearch(''); setPage(0); }} aria-label="Clear search">
                      <ClearIcon size={14} />
                    </IconButton>
                  </InputAdornment>
                ) : undefined,
              }}
            />

            <Box sx={{ flex: 1 }} />

            <ToggleButtonGroup
              size="small"
              exclusive
              value={accessFilter}
              onChange={(_, v) => { if (v !== null) { setAccessFilter(v); setPage(0); } }}
              sx={{ '& .MuiToggleButton-root': { textTransform: 'none', px: 2, fontWeight: 600, fontSize: 13 } }}
            >
              <ToggleButton value="">All access</ToggleButton>
              <ToggleButton value="paid">Paid</ToggleButton>
              <ToggleButton value="free">Free</ToggleButton>
            </ToggleButtonGroup>

            {hasFilters && (
              <Button size="small" startIcon={<ClearIcon size={14} />} onClick={clearFilters} sx={{ color: palette.inkMuted }}>
                Clear
              </Button>
            )}
          </Box>
        </Paper>

        {/* Selected actions bar */}
        {selectedIds.length > 0 && (
          <Paper
            elevation={0}
            sx={{ mb: 2.5, borderRadius: 3, bgcolor: palette.deepTealLight, border: `1px solid ${palette.deepTeal}22` }}
          >
            <Box sx={{ px: 2, py: 1.25, display: 'flex', alignItems: 'center', gap: 1.5, flexWrap: 'wrap' }}>
              <Typography variant="body2" fontWeight={700} color={palette.deepTealDark}>
                {selectedIds.length} selected
              </Typography>
              <Button size="small" variant="outlined" color="warning" onClick={() => setBulkStatusDialog(true)}>
                Bulk status
              </Button>
              <Button size="small" variant="outlined" color="error" onClick={() => setBulkDeleteDialog(true)}>
                Bulk delete
              </Button>
              <Box sx={{ flex: 1 }} />
              <Button size="small" onClick={() => setSelectedIds([])}>Clear</Button>
            </Box>
          </Paper>
        )}

        {/* User grid */}
        {isLoading ? (
          <Grid container spacing={3}>
            {Array.from({ length: 8 }).map((_, i) => (
              <Grid item xs={12} sm={6} md={4} lg={3} key={i}>
                <Card elevation={0}>
                  <CardContent>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mb: 2 }}>
                      <Skeleton variant="circular" width={48} height={48} />
                      <Box sx={{ flex: 1 }}>
                        <Skeleton width="70%" height={18} />
                        <Skeleton width="90%" height={14} />
                      </Box>
                    </Box>
                    <Skeleton width="80%" height={24} sx={{ borderRadius: 999, mb: 1 }} />
                    <Skeleton width="55%" height={14} />
                  </CardContent>
                </Card>
              </Grid>
            ))}
          </Grid>
        ) : users.length === 0 ? (
          <EmptyState
            icon={<UsersIcon size={36} strokeWidth={1.5} />}
            title={hasFilters ? 'No users match these filters' : 'No users yet'}
            message={
              hasFilters
                ? 'Try a different search term or clear the filters to see all users.'
                : 'Registered users will appear here as soon as people sign up.'
            }
            actionLabel={hasFilters ? 'Clear filters' : undefined}
            onAction={hasFilters ? clearFilters : undefined}
          />
        ) : (
          <Grid container spacing={3}>
            {users.map((user) => {
              const sub = activeSubscription(user);
              const isSelected = selectedIds.includes(user.id);
              return (
                <Grid item xs={12} sm={6} md={4} lg={3} key={user.id}>
                  <Card
                    elevation={0}
                    sx={{
                      height: '100%',
                      display: 'flex',
                      flexDirection: 'column',
                      position: 'relative',
                      borderRadius: 3,
                      borderTop: `3px solid ${sub ? palette.gold : palette.warmGray}`,
                      borderColor: isSelected ? palette.deepTeal : undefined,
                      boxShadow: isSelected ? `0 0 0 2px ${palette.deepTeal}33` : undefined,
                      transition: 'all 250ms cubic-bezier(0.4, 0, 0.2, 1)',
                      '&:hover': { transform: 'translateY(-3px)', boxShadow: '0 12px 32px rgba(30,27,46,0.12)' },
                    }}
                  >
                    <Checkbox
                      size="small"
                      checked={isSelected}
                      onChange={() => toggleSelected(user.id)}
                      inputProps={{ 'aria-label': `Select ${user.name}` }}
                      sx={{ position: 'absolute', top: 6, right: 6 }}
                    />

                    <CardContent sx={{ flex: 1, pb: 1 }}>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mb: 1.75, pr: 4 }}>
                        <Avatar
                          src={user.avatar || user.avatarUrl || ''}
                          alt={user.name}
                          sx={{
                            width: 48,
                            height: 48,
                            fontWeight: 700,
                            bgcolor: palette.deepTealLight,
                            color: palette.deepTealDark,
                            border: `2px solid ${user.status === 'ACTIVE' ? palette.emerald : palette.warmGray}`,
                          }}
                        >
                          {user.name?.charAt(0).toUpperCase() || '?'}
                        </Avatar>
                        <Box sx={{ minWidth: 0 }}>
                          <Typography variant="subtitle2" fontWeight={700} noWrap>
                            {user.name}
                          </Typography>
                          <Typography variant="caption" color="text.secondary" noWrap component="div">
                            {user.email || user.phone || 'No contact'}
                          </Typography>
                        </Box>
                      </Box>

                      <Box sx={{ display: 'flex', gap: 0.75, flexWrap: 'wrap', mb: 1.5 }}>
                        <Chip
                          label={sub ? 'Paid' : 'Free'}
                          icon={sub ? <CrownIcon size={13} /> : <UserIcon size={13} />}
                          size="small"
                          sx={{
                            fontWeight: 700,
                            bgcolor: sub ? palette.goldLight : palette.warmGrayLight,
                            color: sub ? '#7A5C00' : palette.inkMuted,
                            '& .MuiChip-icon': { color: 'inherit', ml: 0.75 },
                          }}
                        />
                        <StatusChip status={user.status} />
                        {roleNames(user).slice(0, 2).map((name) => (
                          <Chip
                            key={name}
                            label={name}
                            size="small"
                            variant="outlined"
                            sx={{ borderColor: palette.warmGray }}
                          />
                        ))}
                        {roleNames(user).length > 2 && (
                          <Chip label={`+${roleNames(user).length - 2}`} size="small" variant="outlined" sx={{ borderColor: palette.warmGray }} />
                        )}
                      </Box>

                      {sub ? (
                        <Box
                          sx={{
                            display: 'flex',
                            alignItems: 'center',
                            gap: 1,
                            p: 1.25,
                            borderRadius: 2,
                            bgcolor: palette.goldLight,
                            border: `1px solid ${palette.gold}`,
                          }}
                        >
                          <CrownIcon size={16} color={palette.goldDark} />
                          <Box sx={{ minWidth: 0 }}>
                            <Typography variant="caption" fontWeight={700} display="block" sx={{ color: '#7A5C00' }}>
                              {sub.plan?.name || 'Paid'} plan
                            </Typography>
                            <Typography variant="caption" display="block" sx={{ color: '#7A5C00', opacity: 0.85 }}>
                              Expires {formatDate(sub.endDate)}
                            </Typography>
                          </Box>
                        </Box>
                      ) : (
                        <Box
                          sx={{
                            display: 'flex',
                            alignItems: 'center',
                            gap: 1,
                            p: 1.25,
                            borderRadius: 2,
                            bgcolor: palette.warmGrayLight,
                          }}
                        >
                          <UserIcon size={16} color={palette.inkMuted} />
                          <Typography variant="caption" color="text.secondary">
                            Free account · no active plan
                          </Typography>
                        </Box>
                      )}

                      <Typography variant="caption" color="text.secondary" sx={{ mt: 1.5, display: 'block' }}>
                        Joined {formatDate(user.createdAt)}
                      </Typography>
                    </CardContent>

                    <Divider />

                    <CardActions sx={{ px: 1.5, py: 1, justifyContent: 'space-between' }}>
                      <Typography variant="caption" color="text.secondary">
                        {user._count?.devices ?? 0} device{(user._count?.devices ?? 0) === 1 ? '' : 's'}
                      </Typography>
                      <Box sx={{ display: 'flex', gap: 0.25 }}>
                        <Tooltip title="Assign roles">
                          <IconButton
                            size="small"
                            onClick={() =>
                              setRolesTarget({
                                id: user.id,
                                name: user.name,
                                roleIds: (user.roles || []).map((ur) => ur.role.id),
                              })
                            }
                          >
                            <UserCogIcon size={17} />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Reset password">
                          <IconButton size="small" onClick={() => { setResetDialog(user.id); setNewPassword(''); }}>
                            <ResetIcon size={17} />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Change status">
                          <IconButton size="small" onClick={() => { setStatusDialog({ id: user.id, status: user.status }); setStatusValue(user.status); }}>
                            <RefreshIcon size={17} />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Delete user">
                          <IconButton size="small" color="error" onClick={() => setDeleteDialog({ id: user.id, name: user.name })}>
                            <DeleteIcon size={17} />
                          </IconButton>
                        </Tooltip>
                      </Box>
                    </CardActions>
                  </Card>
                </Grid>
              );
            })}
          </Grid>
        )}

        {/* Pagination */}
        {!isLoading && totalFiltered > 0 && (
          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mt: 3, flexWrap: 'wrap', gap: 2 }}>
            <Typography variant="body2" color="text.secondary">
              Showing {rangeStart}–{rangeEnd} of {totalFiltered.toLocaleString()}
            </Typography>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
              <Button
                variant="outlined"
                size="small"
                startIcon={<ChevronLeftIcon size={16} />}
                onClick={() => setPage(Math.max(0, page - 1))}
                disabled={page === 0 || isFetching}
              >
                Previous
              </Button>
              <Typography variant="body2" sx={{ px: 1, fontWeight: 600 }}>
                Page {page + 1} of {totalPages}
              </Typography>
              <Button
                variant="outlined"
                size="small"
                endIcon={<ChevronRightIcon size={16} />}
                onClick={() => setPage(page + 1)}
                disabled={page + 1 >= totalPages || isFetching}
              >
                Next
              </Button>
            </Box>
          </Box>
        )}

        {/* Status Dialog */}
        <Dialog open={!!statusDialog} onClose={() => setStatusDialog(null)} maxWidth="xs" fullWidth>
          <DialogTitle>Change Status</DialogTitle>
          <DialogContent>
            <FormControl fullWidth sx={{ mt: 2 }}>
              <InputLabel>Status</InputLabel>
              <Select value={statusValue} label="Status" onChange={(e) => setStatusValue(e.target.value)}>
                <MenuItem value="ACTIVE">Active</MenuItem>
                <MenuItem value="SUSPENDED">Suspended</MenuItem>
                <MenuItem value="BLOCKED">Blocked</MenuItem>
                <MenuItem value="DELETED">Deleted</MenuItem>
              </Select>
            </FormControl>
          </DialogContent>
          <DialogActions sx={{ px: 3, pb: 2 }}>
            <Button onClick={() => setStatusDialog(null)}>Cancel</Button>
            <Button variant="contained" onClick={() => statusDialog && statusMutation.mutate({ id: statusDialog.id, status: statusValue })} disabled={statusMutation.isPending}>
              {statusMutation.isPending ? 'Updating…' : 'Save'}
            </Button>
          </DialogActions>
        </Dialog>

        {/* Reset Password Dialog */}
        <Dialog open={!!resetDialog} onClose={() => setResetDialog(null)} maxWidth="xs" fullWidth>
          <DialogTitle>Reset Password</DialogTitle>
          <DialogContent>
            <TextField
              autoFocus
              margin="dense"
              label="New Password"
              type="password"
              fullWidth
              value={newPassword}
              onChange={(e) => setNewPassword(e.target.value)}
              helperText="Minimum 8 characters"
              sx={{ mt: 2, mb: 1 }}
            />
          </DialogContent>
          <DialogActions sx={{ px: 3, pb: 2 }}>
            <Button onClick={() => setResetDialog(null)}>Cancel</Button>
            <Button variant="contained" onClick={() => resetDialog && resetMutation.mutate({ id: resetDialog, password: newPassword })} disabled={resetMutation.isPending || newPassword.length < 8}>
              {resetMutation.isPending ? 'Resetting…' : 'Reset'}
            </Button>
          </DialogActions>
        </Dialog>

        {/* Delete Confirmation Dialog */}
        <Dialog open={!!deleteDialog} onClose={() => setDeleteDialog(null)} maxWidth="xs" fullWidth>
          <DialogTitle>Delete User?</DialogTitle>
          <DialogContent>
            <Typography variant="body2" color="text.secondary">
              Are you sure you want to delete <strong>{deleteDialog?.name}</strong>? This action cannot be undone.
            </Typography>
          </DialogContent>
          <DialogActions sx={{ px: 3, pb: 2 }}>
            <Button onClick={() => setDeleteDialog(null)}>Cancel</Button>
            <Button variant="contained" color="error" onClick={() => deleteDialog && deleteMutation.mutate(deleteDialog.id)} disabled={deleteMutation.isPending}>
              {deleteMutation.isPending ? 'Deleting…' : 'Delete'}
            </Button>
          </DialogActions>
        </Dialog>

        {/* Bulk Status Dialog */}
        <Dialog open={bulkStatusDialog} onClose={() => setBulkStatusDialog(false)} maxWidth="xs" fullWidth>
          <DialogTitle>Bulk Status Change</DialogTitle>
          <DialogContent>
            <Typography variant="body2" color="text.secondary">Set status for {selectedIds.length} users:</Typography>
            <FormControl fullWidth sx={{ mt: 2 }}>
              <InputLabel>Status</InputLabel>
              <Select value={bulkStatusValue} label="Status" onChange={(e) => setBulkStatusValue(e.target.value)}>
                <MenuItem value="SUSPENDED">Suspended</MenuItem>
                <MenuItem value="BLOCKED">Blocked</MenuItem>
                <MenuItem value="DELETED">Deleted</MenuItem>
              </Select>
            </FormControl>
          </DialogContent>
          <DialogActions sx={{ px: 3, pb: 2 }}>
            <Button onClick={() => setBulkStatusDialog(false)}>Cancel</Button>
            <Button variant="contained" color="warning" onClick={() => bulkStatusMutation.mutate({ ids: selectedIds, status: bulkStatusValue })} disabled={bulkStatusMutation.isPending}>
              {bulkStatusMutation.isPending ? 'Updating…' : 'Update'}
            </Button>
          </DialogActions>
        </Dialog>

        {/* Bulk Delete Dialog */}
        <Dialog open={bulkDeleteDialog} onClose={() => setBulkDeleteDialog(false)} maxWidth="xs" fullWidth>
          <DialogTitle>Delete {selectedIds.length} Users?</DialogTitle>
          <DialogContent>
            <Typography variant="body2" color="text.secondary">Are you sure you want to permanently delete {selectedIds.length} users?</Typography>
          </DialogContent>
          <DialogActions sx={{ px: 3, pb: 2 }}>
            <Button onClick={() => setBulkDeleteDialog(false)}>Cancel</Button>
            <Button variant="contained" color="error" onClick={() => bulkDeleteMutation.mutate(selectedIds)} disabled={bulkDeleteMutation.isPending}>
              {bulkDeleteMutation.isPending ? 'Deleting…' : 'Delete'}
            </Button>
          </DialogActions>
        </Dialog>

        {/* Assign Roles Dialog */}
        <AssignRolesDialog user={rolesTarget} onClose={() => setRolesTarget(null)} />
      </Box>
    </FadeIn>
  );
}
