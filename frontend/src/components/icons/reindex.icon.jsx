import { Tooltip } from '@mui/material';
import Icon from '@mui/icons-material/UpdateTwoTone';

export default function ReindexIcon(props) {
  return <Tooltip title={props.title || 'Reindexar'}>
      <Icon {...props} />
    </Tooltip>;
}
