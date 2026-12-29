import { Paper, Box } from '@mui/material';

export default function ObjectsList({
  items,
  getItemId,
  getItemClassName,
  renderItem,
  itemActions,
  style,
}) {
  return <Paper
    elevation={0}
    sx={{
      border: '1px solid',
      borderColor: 'grey.400',
      borderRadius: 1,
      p: 1,
      textAlign: 'center',
      bgcolor: 'background.default',
      transition: 'all 0.2s ease-in-out',
      display: 'flex',
      flexDirection: 'row',
      gap: 1,
      height: '100%',
      flexWrap: 'wrap',
      overflowY: 'auto',
      justifyContent: 'space-evenly',
      alignItems: 'flex-start',
      ...style,
    }}
  >
    {items.map((item, index) => <Box
      key={getItemId(item)}
      className={getItemClassName({item, indexRelativeToCurrentPage: index})}
      display="flex"
      gap={1}
      sx={{
        border: '1px solid',
        borderColor: 'grey.500',
        padding: '.3em .5em',
        borderRadius: '.5em',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        '&:hover': {
          boxShadow: 3,
        },
      }}
    >
      {renderItem(item)}
      {itemActions && <Box
        sx={{
          display: 'flex',
          flexDirection: 'row',
          gap: 1,
          justifyContent: 'space-evenly',
          marginTop: '0.5em',
          ...style?.actions,
        }}
      >
        {(typeof itemActions === 'function' ? itemActions({item}) : itemActions).map((action, index) => <Box key={index}>
          {action}
        </Box>)}
      </Box>}
    </Box>)}
  </Paper>;
}