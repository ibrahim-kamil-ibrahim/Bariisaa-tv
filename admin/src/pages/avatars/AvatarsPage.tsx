import { useRef, useState, type ChangeEvent } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  Box, Button, TextField, Typography, IconButton, Tooltip, Paper, Grid, Skeleton, Chip,
  Dialog, DialogTitle, DialogContent, DialogContentText, DialogActions, Alert,
  CircularProgress, FormControlLabel, Switch, Divider,
} from '@mui/material';
import {
  Trash2, Plus, Check, X, Smile, RefreshCw, Upload, FolderOpen, Pencil,
} from 'lucide-react';
import PageHeader from '../../components/PageHeader';
import FadeIn from '../../components/FadeIn';
import api, { BASE_URL } from '../../services/api';
import { useNotificationStore } from '../../store/notificationStore';

interface Avatar {
  id: string;
  emoji: string;
  imageUrl?: string | null;
  sortOrder: number;
  isActive: boolean;
  createdAt?: string;
  updatedAt?: string;
}

interface UpdateAvatarBody {
  emoji?: string;
  imageUrl?: string | null;
  sortOrder?: number;
  isActive?: boolean;
}

function resolveImageUrl(value: string): string {
  if (/^https?:\/\//i.test(value)) return value;
  return `${BASE_URL}/${value.replace(/^\/+/, '')}`;
}

export default function AvatarsPage() {
  const queryClient = useQueryClient();
  const addNotification = useNotificationStore((s) => s.addNotification);

  const [emoji, setEmoji] = useState('');
  const [imageUrl, setImageUrl] = useState('');
  const [formError, setFormError] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<Avatar | null>(null);
  const [detailTarget, setDetailTarget] = useState<Avatar | null>(null);
  const [editing, setEditing] = useState(false);
  const [editEmoji, setEditEmoji] = useState('');
  const [editImageUrl, setEditImageUrl] = useState('');
  const [editSortOrder, setEditSortOrder] = useState('0');
  const [editActive, setEditActive] = useState(true);
  const [editError, setEditError] = useState('');
  const [uploading, setUploading] = useState(false);
  const [uploadSummary, setUploadSummary] = useState('');

  const fileInputRef = useRef<HTMLInputElement>(null);
  const folderInputRef = useRef<HTMLInputElement>(null);

  const { data, isLoading, isError, error, refetch } = useQuery({
    queryKey: ['avatars'],
    queryFn: () => api.get('/avatars/admin').then((r) => r.data.data),
  });

  const avatars: Avatar[] = Array.isArray(data) ? data : [];

  const createMutation = useMutation({
    mutationFn: (body: { emoji: string; imageUrl?: string }) => api.post('/avatars', body),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['avatars'] });
      setEmoji('');
      setImageUrl('');
      setFormError('');
      addNotification('Avatar added', 'success');
    },
    onError: (err: any) => setFormError(err.response?.data?.message || 'Failed to add avatar'),
  });

  const deleteMutation = useMutation({
    mutationFn: (id: string) => api.delete(`/avatars/${id}`),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['avatars'] });
      setDeleteTarget(null);
      addNotification('Avatar deleted', 'success');
    },
    onError: (err: any) => {
      setDeleteTarget(null);
      addNotification(err.response?.data?.message || 'Failed to delete avatar', 'error');
    },
  });

  const toggleMutation = useMutation({
    mutationFn: ({ id, isActive }: { id: string; isActive: boolean }) =>
      api.put(`/avatars/${id}`, { isActive }),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['avatars'] }),
    onError: (err: any) =>
      addNotification(err.response?.data?.message || 'Failed to update avatar', 'error'),
  });

  const updateMutation = useMutation({
    mutationFn: ({ id, body }: { id: string; body: UpdateAvatarBody }) =>
      api.put(`/avatars/${id}`, body),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['avatars'] });
      setDetailTarget(null);
      setEditing(false);
      setEditError('');
      addNotification('Avatar updated', 'success');
    },
    onError: (err: any) =>
      setEditError(err.response?.data?.message || 'Failed to update avatar'),
  });

  const openDetail = (avatar: Avatar, startEditing = false) => {
    setDetailTarget(avatar);
    setEditing(startEditing);
    setEditEmoji(avatar.emoji);
    setEditImageUrl(avatar.imageUrl ?? '');
    setEditSortOrder(String(avatar.sortOrder));
    setEditActive(avatar.isActive);
    setEditError('');
  };

  const handleSave = () => {
    if (!detailTarget) return;
    const emoji = editEmoji.trim();
    if (!emoji) {
      setEditError('Emoji is required');
      return;
    }
    const sortOrder = Number.parseInt(editSortOrder, 10);
    if (Number.isNaN(sortOrder)) {
      setEditError('Sort order must be a whole number');
      return;
    }
    setEditError('');
    updateMutation.mutate({
      id: detailTarget.id,
      body: {
        emoji,
        imageUrl: editImageUrl.trim() || null,
        sortOrder,
        isActive: editActive,
      },
    });
  };

  const handleAdd = () => {
    if (!emoji.trim()) {
      setFormError('Emoji is required');
      return;
    }
    setFormError('');
    createMutation.mutate({
      emoji: emoji.trim(),
      imageUrl: imageUrl.trim() || undefined,
    });
  };

  const handleImageFiles = async (event: ChangeEvent<HTMLInputElement>) => {
    const input = event.currentTarget;
    const selected = Array.from(input.files ?? []).filter((file) =>
      file.type.startsWith('image/')
    );
    input.value = '';

    if (selected.length === 0) {
      addNotification('No image files selected', 'error');
      return;
    }

    setUploading(true);
    setUploadSummary('');

    try {
      const formData = new FormData();
      selected.forEach((file) => formData.append('files', file));

      const res = await api.post('/avatars/upload', formData, {
        headers: { 'Content-Type': 'multipart/form-data' },
        timeout: 300000,
      });

      const result = res.data?.data ?? {};
      const createdCount = Array.isArray(result.created) ? result.created.length : 0;
      const failed: Array<{ name?: string; error?: string }> = Array.isArray(result.failed)
        ? result.failed
        : [];

      queryClient.invalidateQueries({ queryKey: ['avatars'] });
      addNotification(
        `${createdCount} avatar${createdCount === 1 ? '' : 's'} added${
          failed.length ? ` — ${failed.length} failed` : ''
        }`,
        failed.length ? 'warning' : 'success'
      );

      if (failed.length) {
        setUploadSummary(
          `${failed.length} file${failed.length === 1 ? '' : 's'} could not be imported${
            failed[0]?.error ? `: ${failed[0].error}` : ''
          }`
        );
      }
    } catch (err: any) {
      addNotification(err.response?.data?.message || 'Upload failed', 'error');
    } finally {
      setUploading(false);
    }
  };

  return (
    <FadeIn>
      <Box>
        <PageHeader
          title="Avatars"
          subtitle="Manage the avatars shown during account signup (Step 4)"
        />

        {/* Upload from device / folder */}
        <Paper
          elevation={0}
          sx={{
            p: 2, mb: 3, borderRadius: 3,
            border: '1px solid rgba(30,27,46,0.06)',
          }}
        >
          <Typography variant="subtitle1" fontWeight={700}>
            Upload avatar images
          </Typography>
          <Typography variant="body2" color="text.secondary" sx={{ mt: 0.5 }}>
            Choose one or more images, or select a whole folder. Each image is cropped to
            256×256 and added as an avatar. JPG, PNG, WebP or GIF — max 5 MB each.
          </Typography>
          <Box sx={{ display: 'flex', gap: 1.5, flexWrap: 'wrap', mt: 2 }}>
            <Button
              variant="outlined"
              startIcon={
                uploading ? <CircularProgress size={16} /> : <Upload size={16} />
              }
              disabled={uploading}
              onClick={() => fileInputRef.current?.click()}
              sx={{ borderRadius: 2, textTransform: 'none', fontWeight: 600 }}
            >
              {uploading ? 'Uploading...' : 'Upload images'}
            </Button>
            <Button
              variant="outlined"
              startIcon={<FolderOpen size={16} />}
              disabled={uploading}
              onClick={() => folderInputRef.current?.click()}
              sx={{ borderRadius: 2, textTransform: 'none', fontWeight: 600 }}
            >
              Upload folder
            </Button>
          </Box>

          <input
            ref={fileInputRef}
            type="file"
            accept="image/jpeg,image/png,image/webp,image/gif"
            multiple
            hidden
            onChange={handleImageFiles}
          />
          <input
            ref={folderInputRef}
            type="file"
            accept="image/jpeg,image/png,image/webp,image/gif"
            multiple
            hidden
            onChange={handleImageFiles}
            {...({ webkitdirectory: '', directory: '' } as any)}
          />

          {uploadSummary && (
            <Alert severity="warning" sx={{ mt: 1.5 }}>
              {uploadSummary}
            </Alert>
          )}
        </Paper>

        {/* Add form */}
        <Paper
          elevation={0}
          sx={{
            p: 2, mb: 3, borderRadius: 3,
            border: '1px solid rgba(30,27,46,0.06)',
          }}
        >
          <Box sx={{ display: 'flex', gap: 1.5, flexWrap: 'wrap', alignItems: 'center' }}>
            <TextField
              label="Emoji"
              value={emoji}
              onChange={(e) => setEmoji(e.target.value)}
              size="small"
              placeholder="🦁"
              sx={{ width: 120 }}
            />
            <TextField
              label="Image URL (optional)"
              value={imageUrl}
              onChange={(e) => setImageUrl(e.target.value)}
              size="small"
              sx={{ flex: 1, minWidth: 220 }}
              helperText="Absolute URL or a path such as avatars/my-avatar.png"
            />
            <Button
              variant="contained"
              startIcon={<Plus size={16} />}
              onClick={handleAdd}
              disabled={createMutation.isPending}
              sx={{ borderRadius: 2, textTransform: 'none', fontWeight: 600 }}
            >
              {createMutation.isPending ? 'Adding...' : 'Add Avatar'}
            </Button>
          </Box>
          {formError && (
            <Typography variant="body2" color="error" sx={{ mt: 1 }}>
              {formError}
            </Typography>
          )}
        </Paper>

        {/* Avatar list */}
        {isLoading ? (
          <Grid container spacing={2}>
            {Array.from({ length: 6 }).map((_, i) => (
              <Grid item key={i}>
                <Skeleton variant="rounded" width={112} height={112} sx={{ borderRadius: 3 }} />
              </Grid>
            ))}
          </Grid>
        ) : isError ? (
          <Alert
            severity="error"
            action={
              <Button
                color="inherit"
                size="small"
                startIcon={<RefreshCw size={14} />}
                onClick={() => refetch()}
              >
                Retry
              </Button>
            }
          >
            {`Could not load avatars: ${(error as any)?.response?.data?.message || (error as Error)?.message || 'Unknown error'}`}
          </Alert>
        ) : avatars.length === 0 ? (
          <Paper elevation={0} sx={{ p: 4, textAlign: 'center', borderRadius: 3, border: '1px dashed rgba(30,27,46,0.15)' }}>
            <Smile size={40} color="#6E6A85" style={{ opacity: 0.4 }} />
            <Typography variant="h6" fontWeight={700} sx={{ mt: 1.5 }}>
              No avatars yet
            </Typography>
            <Typography variant="body2" color="text.secondary" sx={{ mt: 0.5 }}>
              Upload images above, or add an emoji avatar manually.
            </Typography>
          </Paper>
        ) : (
          <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 2 }}>
            {avatars.map((a) => (
              <Paper
                key={a.id}
                elevation={0}
                role="button"
                tabIndex={0}
                onClick={() => openDetail(a)}
                onKeyDown={(event) => {
                  if (event.key === 'Enter' || event.key === ' ') {
                    event.preventDefault();
                    openDetail(a);
                  }
                }}
                sx={{
                  width: 112, p: 1.5, borderRadius: 3, textAlign: 'center',
                  border: '1px solid rgba(30,27,46,0.08)',
                  opacity: a.isActive ? 1 : 0.45,
                  cursor: 'pointer',
                  transition: 'border-color 120ms ease, box-shadow 120ms ease',
                  '&:hover': {
                    borderColor: 'rgba(30,27,46,0.24)',
                    boxShadow: '0 6px 18px rgba(30,27,46,0.10)',
                  },
                }}
              >
                {a.imageUrl ? (
                  <Box
                    component="img"
                    src={resolveImageUrl(a.imageUrl)}
                    alt={a.emoji}
                    sx={{ width: 56, height: 56, borderRadius: '50%', objectFit: 'cover', mx: 'auto', bgcolor: '#EEE8FA' }}
                  />
                ) : (
                  <Typography fontSize={48} lineHeight={1.2}>{a.emoji}</Typography>
                )}
                <Chip
                  label={a.isActive ? 'Active' : 'Hidden'}
                  size="small"
                  color={a.isActive ? 'success' : 'default'}
                  sx={{ height: 18, fontSize: 10, mt: 0.5 }}
                />
                <Typography
                  variant="caption"
                  color="text.secondary"
                  display="block"
                  sx={{ mt: 0.25, lineHeight: 1.2 }}
                >
                  #{a.sortOrder}
                </Typography>
                <Box sx={{ display: 'flex', justifyContent: 'center', mt: 0.5 }}>
                  <Tooltip title={a.isActive ? 'Hide' : 'Show'}>
                    <IconButton
                      size="small"
                      onClick={(event) => {
                        event.stopPropagation();
                        toggleMutation.mutate({ id: a.id, isActive: !a.isActive });
                      }}
                    >
                      {a.isActive ? <Check size={15} color="#2e7d32" /> : <X size={15} color="#9e9e9e" />}
                    </IconButton>
                  </Tooltip>
                  <Tooltip title="Edit">
                    <IconButton
                      size="small"
                      onClick={(event) => {
                        event.stopPropagation();
                        openDetail(a, true);
                      }}
                    >
                      <Pencil size={15} />
                    </IconButton>
                  </Tooltip>
                  <Tooltip title="Delete">
                    <IconButton
                      size="small"
                      color="error"
                      onClick={(event) => {
                        event.stopPropagation();
                        setDeleteTarget(a);
                      }}
                    >
                      <Trash2 size={15} />
                    </IconButton>
                  </Tooltip>
                </Box>
              </Paper>
            ))}
          </Box>
        )}

        {/* Avatar detail / edit */}
        <Dialog
          open={!!detailTarget}
          onClose={() => {
            if (!updateMutation.isPending) {
              setDetailTarget(null);
              setEditing(false);
            }
          }}
          maxWidth="sm"
          fullWidth
        >
          <DialogTitle sx={{ fontWeight: 700 }}>
            {editing ? 'Edit avatar' : 'Avatar details'}
          </DialogTitle>
          <DialogContent dividers>
            {detailTarget && (
              <Box sx={{ display: 'flex', gap: 2.5, flexWrap: 'wrap' }}>
                <Box
                  sx={{
                    width: 132,
                    height: 132,
                    flexShrink: 0,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    borderRadius: 3,
                    bgcolor: '#EEE8FA',
                    overflow: 'hidden',
                  }}
                >
                  {(editing ? editImageUrl.trim() : detailTarget.imageUrl) ? (
                    <Box
                      component="img"
                      src={resolveImageUrl(
                        editing ? editImageUrl.trim() : (detailTarget.imageUrl ?? '')
                      )}
                      alt={editing ? editEmoji : detailTarget.emoji}
                      sx={{ width: '100%', height: '100%', objectFit: 'cover' }}
                    />
                  ) : (
                    <Typography fontSize={72} lineHeight={1}>
                      {editing ? editEmoji || '🙂' : detailTarget.emoji}
                    </Typography>
                  )}
                </Box>

                <Box sx={{ flex: 1, minWidth: 220 }}>
                  {editing ? (
                    <>
                      <TextField
                        label="Emoji / label"
                        value={editEmoji}
                        onChange={(event) => setEditEmoji(event.target.value)}
                        size="small"
                        fullWidth
                        helperText="Shown when no image is set"
                      />
                      <TextField
                        label="Image URL"
                        value={editImageUrl}
                        onChange={(event) => setEditImageUrl(event.target.value)}
                        size="small"
                        fullWidth
                        sx={{ mt: 1.5 }}
                        helperText="http(s) URL or a path such as avatars/my-avatar.webp"
                      />
                      <Box
                        sx={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: 2,
                          flexWrap: 'wrap',
                          mt: 1.5,
                        }}
                      >
                        <TextField
                          label="Sort order"
                          type="number"
                          value={editSortOrder}
                          onChange={(event) => setEditSortOrder(event.target.value)}
                          size="small"
                          sx={{ width: 130 }}
                        />
                        <FormControlLabel
                          control={
                            <Switch
                              checked={editActive}
                              onChange={(event) => setEditActive(event.target.checked)}
                            />
                          }
                          label={editActive ? 'Active (shown in app)' : 'Hidden'}
                        />
                      </Box>
                      <Typography
                        variant="caption"
                        color="text.secondary"
                        display="block"
                        sx={{ mt: 1.5 }}
                      >
                        Existing users keep their selected avatar; this only changes the
                        catalog and signup grid.
                      </Typography>
                    </>
                  ) : (
                    <Box
                      sx={{
                        display: 'grid',
                        gridTemplateColumns: '110px 1fr',
                        rowGap: 1,
                        columnGap: 2,
                      }}
                    >
                      <Typography variant="body2" color="text.secondary">
                        ID
                      </Typography>
                      <Typography variant="body2" sx={{ wordBreak: 'break-all' }}>
                        {detailTarget.id}
                      </Typography>

                      <Typography variant="body2" color="text.secondary">
                        Emoji / label
                      </Typography>
                      <Typography variant="body2">{detailTarget.emoji}</Typography>

                      <Typography variant="body2" color="text.secondary">
                        Image
                      </Typography>
                      <Typography variant="body2" sx={{ wordBreak: 'break-all' }}>
                        {detailTarget.imageUrl
                          ? resolveImageUrl(detailTarget.imageUrl)
                          : 'Emoji only'}
                      </Typography>

                      <Typography variant="body2" color="text.secondary">
                        Sort order
                      </Typography>
                      <Typography variant="body2">{detailTarget.sortOrder}</Typography>

                      <Typography variant="body2" color="text.secondary">
                        Status
                      </Typography>
                      <Typography variant="body2">
                        {detailTarget.isActive ? 'Active (shown in app)' : 'Hidden'}
                      </Typography>

                      {detailTarget.createdAt && (
                        <>
                          <Typography variant="body2" color="text.secondary">
                            Created
                          </Typography>
                          <Typography variant="body2">
                            {new Date(detailTarget.createdAt).toLocaleString()}
                          </Typography>
                        </>
                      )}

                      {detailTarget.updatedAt && (
                        <>
                          <Typography variant="body2" color="text.secondary">
                            Updated
                          </Typography>
                          <Typography variant="body2">
                            {new Date(detailTarget.updatedAt).toLocaleString()}
                          </Typography>
                        </>
                      )}
                    </Box>
                  )}
                </Box>
              </Box>
            )}

            {editError && (
              <Alert severity="error" sx={{ mt: 2 }}>
                {editError}
              </Alert>
            )}
          </DialogContent>
          <DialogActions>
            <Button
              color="inherit"
              disabled={updateMutation.isPending}
              onClick={() => {
                setDetailTarget(null);
                setEditing(false);
              }}
            >
              Close
            </Button>
            {editing ? (
              <Button
                variant="contained"
                onClick={handleSave}
                disabled={updateMutation.isPending}
              >
                {updateMutation.isPending ? 'Saving...' : 'Save changes'}
              </Button>
            ) : (
              <Button
                variant="contained"
                startIcon={<Pencil size={16} />}
                onClick={() => setEditing(true)}
              >
                Edit
              </Button>
            )}
          </DialogActions>
        </Dialog>

        {/* Delete confirmation */}
        <Dialog open={!!deleteTarget} onClose={() => setDeleteTarget(null)} maxWidth="xs" fullWidth>
          <DialogTitle sx={{ fontWeight: 700 }}>Delete Avatar?</DialogTitle>
          <DialogContent>
            <DialogContentText>
              {deleteTarget?.emoji} will be removed from the signup list. Users who already picked
              it keep their current avatar. This cannot be undone.
            </DialogContentText>
          </DialogContent>
          <DialogActions>
            <Button onClick={() => setDeleteTarget(null)} color="inherit">Cancel</Button>
            <Button
              variant="contained"
              color="error"
              disabled={deleteMutation.isPending}
              onClick={() => deleteTarget && deleteMutation.mutate(deleteTarget.id)}
            >
              {deleteMutation.isPending ? 'Deleting...' : 'Delete'}
            </Button>
          </DialogActions>
        </Dialog>
      </Box>
    </FadeIn>
  );
}
